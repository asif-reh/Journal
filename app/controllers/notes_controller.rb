class NotesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_note, only: %i[ show edit update destroy generate_insight ]

  # GET /notes or /notes.json
  def index
    @notes = current_user.notes.order(date: :desc)
  end

  # GET /notes/1 or /notes/1.json
  def show
  end

  # GET /notes/new
  def new
    @note = current_user.notes.new
  end

  # GET /notes/1/edit
  def edit
  end

  # POST /notes or /notes.json
  def create
    @note = current_user.notes.new(note_params)

    respond_to do |format|
      if @note.save
        format.html { redirect_to @note, notice: "Note was successfully created." }
        format.json { render :show, status: :created, location: @note }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @note.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /notes/1 or /notes/1.json
  def update
    respond_to do |format|
      if @note.update(note_params)
        format.html { redirect_to @note, notice: "Note was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @note }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @note.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /notes/1 or /notes/1.json
  def destroy
    @note.destroy!

    respond_to do |format|
      format.html { redirect_to notes_path, notice: "Note was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  # POST /notes/:id/generate_insight
  def generate_insight
    service = AiService.new
    insight = service.summarize(@note.content.to_s)
    if insight.present?
      @note.update(ai_insight: insight)
      redirect_to @note, notice: "AI insight generated."
    else
      msg = "No insight generated"
      msg += ": #{service.last_error}" if service.respond_to?(:last_error) && service.last_error.present?
      redirect_to @note, alert: msg
    end
  end

  # GET /notes/export
  def export
    @notes = current_user.notes.order(date: :desc)
    pdf = Prawn::Document.new
    pdf.text "Your Notes", size: 18, style: :bold
    pdf.move_down 10
    @notes.each do |n|
      pdf.text "#{n.date&.strftime('%Y-%m-%d') || ''} — #{n.title}", style: :bold
      pdf.text n.content.to_s
      pdf.move_down 8
    end
    send_data pdf.render, filename: "notes.pdf", type: "application/pdf", disposition: "inline"
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_note
      @note = current_user.notes.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def note_params
      params.require(:note).permit(:title, :content, :date)
    end
end
