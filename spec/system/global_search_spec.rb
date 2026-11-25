require "system_helper"

RSpec.describe "Admin: Global search", type: :system do
  let(:admin) { create(:admin) }
  let!(:operator) { create(:operator, name: "Searchable Timber") }

  before do
    sign_in admin
    visit "/admin/dashboard"
  end

  it "opens with the keyboard shortcut and goes to the selected record" do
    find("body").send_keys([:control, "k"])

    within "#global-search" do
      find(".global-search__input").send_keys("Searchable")
      expect(page).to have_css(".global-search__result.is-active", text: "Searchable Timber")
      find(".global-search__input").send_keys(:enter)
    end

    expect(page).to have_current_path(admin_producer_path(operator))
  end

  it "opens the record when Enter is pressed before results arrive" do
    click_button "Search"
    find("#global-search .global-search__input").send_keys("Searchable Timber", :enter)

    expect(page).to have_current_path(admin_producer_path(operator))
  end

  it "finds menu pages" do
    click_button "Search"

    within "#global-search" do
      find(".global-search__input").send_keys("fmu alloc")
      expect(page).to have_css(".global-search__result", text: "Fmu allocations")
      expect(page).to have_css(".global-search__result-details", text: "Private sector › Settings › Fmu allocations")
      find(".global-search__input").send_keys(:enter)
    end

    expect(page).to have_current_path(admin_fmu_operators_path)
  end

  it "shows a message when nothing matches" do
    click_button "Search"
    find("#global-search .global-search__input").send_keys("zzzz-nothing-matches")

    expect(page).to have_css("#global-search .global-search__empty", text: "No results")
  end
end
