require 'rails_helper'

RSpec.describe "goals/index", type: :view do
  before(:each) do
    assign(:goals, [
      Goal.create!(
        description: "Description",
        achieved: false
      ),
      Goal.create!(
        description: "Description",
        achieved: false
      )
    ])
  end

  it "renders a list of goals" do
    render
    cell_selector = 'div>p'
    assert_select cell_selector, text: Regexp.new("Description".to_s), count: 2
    assert_select cell_selector, text: Regexp.new(false.to_s), count: 2
  end
end
