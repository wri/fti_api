require "system_helper"

RSpec.describe "Admin: go to page in the index footer", type: :system do
  let(:admin) { create(:admin) }

  before do
    create_list(:holding, 25)
    sign_in admin
  end

  it "opens the typed page, keeping the other params" do
    visit "/admin/holdings?order=name_asc&per_page=10"

    find(".pagination_go_to_page input").fill_in(with: "3").send_keys(:enter)

    expect(page).to have_css(".pagination .page.current", text: "3")
    expect(page).to have_current_path("/admin/holdings", ignore_query: true)
    expect(current_params).to include("page" => "3", "order" => "name_asc", "per_page" => "10")
  end

  it "stays on the page when the number is past the last page" do
    visit "/admin/holdings?per_page=10"

    input = find(".pagination_go_to_page input")
    input.fill_in(with: "4").send_keys(:enter)

    expect(input.evaluate_script("this.validity.rangeOverflow")).to be(true)
    expect(page).to have_css(".pagination .page.current", text: "1")
    expect(current_params).not_to have_key("page")
  end

  it "is not shown when everything fits on one page" do
    visit "/admin/holdings"

    expect(page).to have_css("#index_footer .pagination_information")
    expect(page).to have_no_css(".pagination_go_to_page")
  end

  def current_params
    Rack::Utils.parse_query(URI.parse(page.current_url).query)
  end
end
