require "system_helper"

RSpec.describe "Admin: collapsible sidebar", type: :system do
  let(:admin) { create(:admin) }
  let(:holding) { create(:holding) }

  before do
    create(:operator, holding: holding)
    sign_in admin
  end

  it "keeps the index sidebar collapsed for that resource only" do
    visit "/admin/holdings"
    find(".sidebar_toggle_btn").click

    expect(page).to have_css("#active_admin_content.collapsed_sidebar")
    expect(page).to have_no_css("#filters_sidebar_section")

    visit "/admin/holdings"
    expect(page).to have_css("#active_admin_content.collapsed_sidebar")
    expect(page).to have_no_css("#filters_sidebar_section")

    visit "/admin/producers"
    expect(page).to have_css("#filters_sidebar_section")

    visit "/admin/holdings"
    find(".sidebar_toggle_btn").click
    visit "/admin/holdings"
    expect(page).to have_css("#filters_sidebar_section")
  end

  it "does not collapse the sidebar of other pages" do
    visit "/admin/holdings"
    find(".sidebar_toggle_btn").click

    visit "/admin/holdings/#{holding.id}"
    expect(page).to have_css("#producers_sidebar_section")
    expect(page).to have_no_css(".sidebar_toggle_btn")
  end
end
