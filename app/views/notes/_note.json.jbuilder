json.extract! note, :id, :title, :content, :date, :created_at, :updated_at
json.url note_url(note, format: :json)
