
require "httparty"

class AiService
  # Default to a widely-supported model; allow override via GEMINI_MODEL
  DEFAULT_MODEL = "gemini-1.5-flash-latest"
  MODEL = ENV.fetch("GEMINI_MODEL", DEFAULT_MODEL)

  attr_reader :last_error

  def initialize(api_key = ENV["GEMINI_API_KEY"])
    @api_key = api_key
  end

  def summarize(note_content)
    if note_content.to_s.strip.empty?
      @last_error = "Note content is empty"
      return nil
    end
    if @api_key.to_s.strip.empty?
      @last_error = "Missing GEMINI_API_KEY"
      return nil
    end

    prompt = <<~PROMPT
      You are an AI learning coach. Read ONLY the note below and produce an answer.
      Do NOT ask for more input. Respond directly in this format:

      Summary:
      - ...
      - ...

      Next steps:
      - ...
      - ...

      Note:
      #{note_content}
    PROMPT

    body = { contents: [ { parts: [ { text: prompt } ] } ] }

    # Try model/endpoint combinations to maximize compatibility
    models = [ MODEL, DEFAULT_MODEL, "gemini-1.5-flash", "gemini-pro" ]
    versions = [ "v1", "v1beta" ]

    models.each do |m|
      versions.each do |v|
        url = "https://generativelanguage.googleapis.com/#{v}/models/#{m}:generateContent"
        begin
          response = HTTParty.post(
            url,
            body: body.to_json,
            headers: { "Content-Type" => "application/json", "x-goog-api-key" => @api_key },
            timeout: 20
          )
          parsed = response.parsed_response rescue {}

          if response.code == 200 && parsed.is_a?(Hash)
            text = extract_text(parsed)
            return text if text.present?
            @last_error = "Empty response from model (#{m}, #{v})"
          else
            # If NOT_FOUND, try the next combo; otherwise stop early
            if parsed.is_a?(Hash) && parsed.dig("error", "status") == "NOT_FOUND"
              Rails.logger.warn("Gemini model not found: #{m} on #{v}")
              next
            end
            @last_error = summarize_error(response, parsed, m, v)
            Rails.logger.error(@last_error)
            return nil
          end
        rescue Net::OpenTimeout, Net::ReadTimeout
          @last_error = "Timeout calling Gemini (#{m}, #{v})"
          Rails.logger.warn(@last_error)
          next
        end
      end
    end

    # Fallback: discover models from ListModels and try the first suitable one
    discovered = discover_supported_model
    if discovered
      v, m = discovered.values_at(:version, :model)
      url = "https://generativelanguage.googleapis.com/#{v}/models/#{m}:generateContent"
      response = HTTParty.post(
        url,
        body: body.to_json,
        headers: { "Content-Type" => "application/json", "x-goog-api-key" => @api_key },
        timeout: 20
      )
      parsed = response.parsed_response rescue {}
      if response.code == 200
        text = extract_text(parsed)
        return text if text.present?
        @last_error = "Empty response from discovered model (#{m}, #{v})"
      else
        @last_error = summarize_error(response, parsed, m, v)
      end
    end

    Rails.logger.error(@last_error || "Gemini API: exhausted all combinations with no success, and discovery failed")
    nil
  rescue Net::OpenTimeout, Net::ReadTimeout => e
    @last_error = "Timeout calling Gemini"
    Rails.logger.error("Gemini timeout: #{e.class}: #{e.message}")
    nil
  rescue => e
    @last_error = e.message
    Rails.logger.error("Gemini summarize error: #{e.class}: #{e.message}")
    nil
  end

  private
  # Try to list available models and pick one that supports generateContent
  def discover_supported_model
    [ "v1", "v1beta" ].each do |v|
      begin
        resp = HTTParty.get(
          "https://generativelanguage.googleapis.com/#{v}/models",
          headers: { "x-goog-api-key" => @api_key },
          timeout: 15
        )
        parsed = resp.parsed_response rescue {}
        next unless resp.code == 200 && parsed.is_a?(Hash)
        models = parsed["models"]
        next unless models.is_a?(Array)

        # Prefer latest/flash models, then any gemini model
        preferred = models.select { |m| m["name"].include?("gemini") }
        preferred.sort_by! { |m| [ (m["name"].include?("latest") ? 0 : 1), (m["name"].include?("flash") ? 0 : 1), m["name"] ] }
        candidate = preferred.first || models.first
        if candidate && candidate["name"]
          model_name = candidate["name"].split("/").last # may be projects/*/locations/*/models/* or models/*
          return { version: v, model: model_name }
        end
      rescue Net::OpenTimeout, Net::ReadTimeout
        next
      end
    end
    nil
  end
  def summarize_error(response, parsed, model, version)
    if parsed.is_a?(Hash) && parsed["error"].is_a?(Hash)
      code = parsed["error"]["code"]
      status = parsed["error"]["status"]
      message = parsed["error"]["message"]
      "Gemini API error (#{version}, #{model}) #{status || code}: #{message}"
    else
      "Gemini API error (#{version}, #{model}) HTTP #{response.code}"
    end
  end
  # Safely extract concatenated text from first candidate
  def extract_text(parsed)
    candidates = parsed["candidates"]
    return nil unless candidates.is_a?(Array) && candidates.any?

    content = candidates[0]["content"]
    parts = content.is_a?(Hash) ? content["parts"] : nil
    return nil unless parts.is_a?(Array) && parts.any?

    texts = parts.map { |p| p.is_a?(Hash) ? p["text"].to_s : nil }.compact
    texts.reject(&:empty?).join("\n").presence
  end
end
