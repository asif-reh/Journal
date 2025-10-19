class AiService
  def initialize(client = OpenAI::Client.new(access_token: ENV["OPENAI_API_KEY"]))
    @client = client
  end

  def summarize(note_content)
    return nil if note_content.to_s.strip.empty?

    response = @client.chat(parameters: {
      model: "gpt-4o-mini",
      messages: [
        { role: "user", content: "Summarize this learning note and suggest next steps: #{note_content}" }
      ]
    })
    response.dig("choices", 0, "message", "content")
  rescue => e
    Rails.logger.error("AI summarize error: #{e.message}")
    nil
  end
end
