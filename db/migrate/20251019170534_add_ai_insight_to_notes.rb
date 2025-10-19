class AddAiInsightToNotes < ActiveRecord::Migration[8.0]
  def change
    add_column :notes, :ai_insight, :text
  end
end
