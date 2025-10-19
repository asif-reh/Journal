require 'rails_helper'

RSpec.describe "goals/show", type: :view do
  before(:each) do
    assign(:goal, Goal.create!(
      description: "Description",
      achieved: false
    ))
  end

  it "renders attributes in <p>" do
    render
    expect(rendered).to match(/Description/)
    expect(rendered).to match(/false/)
  end
end
