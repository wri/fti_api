require "system_helper"

RSpec.describe "Admin: design switch", type: :system do
  before { sign_in create(:admin) }

  it "starts in the classic design and switches to the new one and back" do
    visit "/admin/producers"
    expect(page).to have_css(".custom_admin_header .user-menu-toggle")
    expect(page).to have_css("#filters_sidebar_section")
    expect(page).to have_css("link[href*='active_admin_classic']", visible: false)

    find(".user-menu-toggle").hover
    click_link "Use the new design"

    expect(page).to have_css("#side-nav")
    expect(page).to have_no_css("link[href*='active_admin_classic']", visible: false)

    find(".user-nav summary").click
    click_link "Use the classic design"

    expect(page).to have_css(".custom_admin_header .user-menu-toggle")
  end
end
