require "system_helper"

RSpec.describe "Admin: scopes that don't fit on one line", type: :system do
  let(:admin) { create(:admin) }

  before { sign_in admin }

  it "moves them into the More dropdown, keeping the selected scope in the bar" do
    visit "/admin/observations"
    page.current_window.resize_to(700, 800)

    open_more
    hidden_scope = find(".scope-more__menu li.scope", match: :first)
    hidden_scope_name = hidden_scope.find("a").text(normalize_ws: true)
    hidden_scope.find("a").click

    expect(page).to have_css(".table_tools_segmented_control > li.scope.selected", text: hidden_scope_name)
    expect(page).to have_no_css(".scope-more__menu li.selected", visible: :all)
  end

  it "closes the dropdown on Escape and on a click outside" do
    visit "/admin/observations"
    page.current_window.resize_to(700, 800)

    open_more
    find(".scope-more summary").send_keys(:escape)
    expect(page).to have_no_css(".scope-more__menu")

    open_more
    find("#page_title").click
    expect(page).to have_no_css(".scope-more__menu")
  end

  it "hides More when all scopes fit" do
    visit "/admin/categories"

    expect(page).to have_css(".table_tools_segmented_control li.scope", minimum: 3)
    expect(page).to have_css(".scope-more", visible: :hidden)
  end

  it "does not add More to bars with fewer than 3 scopes" do
    visit "/admin/users"

    expect(page).to have_css(".table_tools_segmented_control li.scope", count: 2)
    expect(page).to have_no_css(".scope-more", visible: :all)
  end

  def open_more
    find(".scope-more summary", text: "More").click
    expect(page).to have_css(".scope-more__menu li.scope")
  end
end
