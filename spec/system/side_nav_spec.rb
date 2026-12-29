require "system_helper"

RSpec.describe "Admin: sidebar navigation", type: :system do
  let(:admin) { create(:admin) }

  before do
    sign_in admin
    visit "/admin"
    page.execute_script("document.cookie = '#{AdminDesignHelper::ADMIN_DESIGN_COOKIE}=sidebar; path=/admin'")
    visit "/admin/producers"
  end

  def panel(title)
    have_css(".nav-group__header", text: title)
  end

  it "shows the panel of a group while the mouse is over it" do
    expect(page).to have_button("Private sector")
    expect(page).to have_no_css(".nav-group__panel")

    find(".nav-group__toggle", text: "Users").hover
    expect(page).to panel("User management")

    find(".nav-group__toggle", text: "Monitoring").hover
    expect(page).to panel("Independent Monitoring")
    expect(page).to have_no_css(".nav-group__header", text: "User management")

    find("#titlebar_right").hover
    expect(page).to have_no_css(".nav-group__panel")

    find(".nav-group__toggle", text: "Users").hover
    find("#side-nav a", text: "Notification groups").click
    expect(page).to have_current_path(admin_notification_groups_path)
  end

  it "keeps a pinned panel open beside the page, on the group of the current page" do
    find(".nav-group__toggle", text: "Private sector").hover
    click_button "Keep menu open"
    find("#titlebar_right").hover
    expect(page).to panel("Private sector")

    click_link "Sawmills"
    expect(page).to have_current_path(admin_sawmills_path)
    expect(page).to have_css("#side-nav a.is-current", text: "Sawmills")

    find(".nav-group__toggle", text: "Content").hover
    expect(page).to panel("Static content")
    find("#titlebar_right").hover
    expect(page).to panel("Private sector")

    click_button "Collapse menu"
    expect(page).to have_no_css(".nav-group__panel")
    visit "/admin/producers"
    expect(page).to have_button("Private sector")
    expect(page).to have_no_css(".nav-group__panel")
  end

  it "opens and closes a panel with the keyboard" do
    toggle = find(".nav-group__toggle", text: "Government")
    toggle.send_keys(:enter)
    expect(page).to panel("Government sector")
    expect(toggle["aria-expanded"]).to eq("true")

    toggle.send_keys(:tab, :tab, :escape)
    expect(page).to have_no_css(".nav-group__panel")
    expect(page.evaluate_script("document.activeElement.textContent")).to include("Government")
  end

  it "lists its links in the global search with the groups they are in" do
    click_button "Search"
    find("#global-search .global-search__input").send_keys("fmu alloc")

    expect(page).to have_css(".global-search__result-details", text: "Private sector › Settings › FMU allocations")
  end

  context "when on a narrow screen" do
    before { page.current_window.resize_to(800, 800) }

    after { page.current_window.resize_to(1200, 800) }

    it "opens as a drawer with groups that fold" do
      expect(page).to have_no_css("#side-nav")
      click_button "Menu"

      expect(page).to have_link("Sawmills")
      expect(page).to have_no_link("Newsletters")
      click_button "Static content"
      expect(page).to have_link("Newsletters")
      click_button "Private sector"
      expect(page).to have_no_link("Sawmills")

      find("body").send_keys(:escape)
      expect(page).to have_no_css("#side-nav")
    end
  end
end
