require "system_helper"

RSpec.describe "Admin: index filters bar", type: :system do
  let(:admin) { create(:admin) }
  let!(:ngo) { create(:ngo) }

  before do
    sign_in admin
    visit "/admin"
    page.execute_script("document.cookie = '#{AdminDesignHelper::ADMIN_DESIGN_COOKIE}=sidebar; path=/admin'")
  end

  it "keeps the main filters in a row and the rest in a drawer, showing the ones applied from it as chips" do
    visit "/admin/users"
    expect(page).to have_css("#filters_sidebar_section label", text: "Email")
    expect(page).to have_no_css("#filters_sidebar_section label", text: "Role")

    click_button "More filters"
    expect(page).to have_css(".filters-drawer label", text: "Role")
    find(".filters-drawer").send_keys(:escape)
    expect(page).to have_no_css(".filters-drawer label", text: "Role")

    click_button "More filters"
    select2("Admin", from: "Role")
    within(".filters-drawer") { click_button "Filter" }

    expect(page).to have_css(".active-filter", text: "Role: Admin")
    expect(page).to have_css(".filters-more-btn .filters-count", text: "1")
    expect(page).to have_css("table#index_table_users", text: admin.email)
    expect(page).to have_no_css("table#index_table_users", text: ngo.email)

    select2(admin.email, from: "Email")
    within("form.filter_form > .buttons") { click_button "Filter" }
    expect(select2_selected_options(from: "Email")).to eq([admin.email])

    click_button "Remove filter: Role"
    expect(page).to have_no_css(".active-filter")
    expect(select2_selected_options(from: "Email")).to eq([admin.email])
    expect(page).to have_no_css("table#index_table_users", text: ngo.email)

    click_link "Clear Filters"
    expect(page).to have_css("table#index_table_users", text: ngo.email)
  end

  it "clears the search when the last applied filter is removed" do
    visit "/admin/users"
    click_button "More filters"
    select2("Admin", from: "Role")
    within(".filters-drawer") { click_button "Filter" }
    expect(page).to have_no_css("table#index_table_users", text: ngo.email)

    click_button "Remove filter: Role"
    expect(page).to have_no_css(".active-filter")
    expect(page).to have_css("table#index_table_users", text: ngo.email)
  end

  it "filters by date with the browser's date fields, including the whole last day" do
    ngo.update!(created_at: Time.zone.local(2020, 3, 10, 15, 30))
    visit "/admin/users"
    click_button "More filters"
    fill_in "q_created_at_gteq", with: Date.new(2020, 3, 1)
    fill_in "q_created_at_lteq_datetime", with: Date.new(2020, 3, 10)
    within(".filters-drawer") { click_button "Filter" }

    expect(page).to have_css(".active-filter", text: "Created at: 2020-03-01 – 2020-03-10")
    expect(page).to have_css("table#index_table_users", text: ngo.email)
    expect(page).to have_no_css("table#index_table_users", text: admin.email)

    click_button "More filters"
    expect(page).to have_css("input[type=date][value='2020-03-01'][aria-label='Created at: From']")
    expect(page).to have_css("input[type=date][value='2020-03-10'][aria-label='Created at: To']")
  end

  it "shows all filters in the row when there are only a few" do
    visit "/admin/monitors"
    expect(page).to have_css("#filters_sidebar_section label", text: "Country")
    expect(page).to have_no_button("More filters")
  end
end
