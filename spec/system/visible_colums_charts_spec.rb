require "system_helper"

RSpec.describe "Admin: Visible Columns and Charts", type: :system do
  let(:admin) { create(:admin) }

  before do
    country1 = create(:country, name: "Poland")
    country2 = create(:country, name: "Germany")
    operator1 = create(:operator, fa_id: "FA1", country: country1)
    operator2 = create(:operator, fa_id: "FA2", country: country2)

    travel_to 2.days.ago do
      create(:operator_document_country, operator: operator1, force_status: "doc_valid")
      create(:operator_document_country, operator: operator1)
      create(:operator_document_country, operator: operator2, force_status: "doc_valid")
      create(:operator_document_country, operator: operator2)
    end

    travel_to 1.day.ago do
      create(:operator_document_country, operator: operator1, force_status: "doc_valid")
    end

    [2.days.ago, Date.yesterday, Time.zone.today].each do |date|
      # nil represents all countries
      [country1.id, country2.id, nil].each do |country_id|
        OperatorDocumentStatistic.generate_for_country_and_day(country_id, date)
      end
    end
  end

  before do
    sign_in admin
    visit "/admin/producer_documents_dashboards"
  end

  it "should sync columns and chart visibility" do
    sleep 1 # wait for chart to be rendered
    open_column_picker
    # toggle valid visible column and see if column disappear/appear in table and on the chart
    # expect input checkbox to be checked
    expect(page).to have_checked_field("column-picker-valid_count")
    expect(page).to have_selector("th.col-valid_count", visible: true)
    expect(get_legend_item("Valid")["hidden"]).to eq(false)
    page.uncheck("column-picker-valid_count")
    expect(page).not_to have_checked_field("column-picker-valid_count")
    expect(page).not_to have_selector("th.col-valid_count", visible: true)
    expect(get_legend_item("Valid")["hidden"]).to eq(true)
    close_column_picker
    # toggle valid in chart legend and see if column disappear/appear in table and on the chart and checkbox is changed as well
    legend_item_valid_hitbox = get_legend_item_hitbox("Valid")
    # the click goes by coordinates, so the legend must be on screen and clear of the sticky top bar
    page.execute_script("document.getElementById('chart-1').scrollIntoView({block: 'center'})")
    chart_x = page.evaluate_script("document.getElementById('chart-1').getBoundingClientRect().x")
    chart_y = page.evaluate_script("document.getElementById('chart-1').getBoundingClientRect().y")
    legend_item_valid_x = chart_x + legend_item_valid_hitbox["left"] + 10
    legend_item_valid_y = chart_y + legend_item_valid_hitbox["top"] + 3
    page.driver.browser.mouse.click(x: legend_item_valid_x, y: legend_item_valid_y)
    open_column_picker
    expect(page).to have_checked_field("column-picker-valid_count")
    expect(page).to have_selector("th.col-valid_count", visible: true)
    expect(get_legend_item("Valid")["hidden"]).to eq(false)
    # once there was something wrong after clicking on the legend item, so test clicking on checkbox again
    page.uncheck("column-picker-valid_count")
    expect(page).not_to have_checked_field("column-picker-valid_count")
    expect(page).not_to have_selector("th.col-valid_count", visible: true)
    expect(get_legend_item("Valid")["hidden"]).to eq(true)
  end

  it "should save columns visibility in local storage" do
    sleep 1 # wait for chart to be rendered
    open_column_picker
    # expect input checkbox to be checked
    expect(page).to have_checked_field("column-picker-valid_count")
    expect(page).to have_selector("th.col-valid_count", visible: true)
    page.uncheck("column-picker-valid_count")
    expect(page).not_to have_checked_field("column-picker-valid_count")
    expect(page).not_to have_selector("th.col-valid_count", visible: true)
    # reload page
    page.evaluate_script("window.location.reload()")
    sleep 1 # wait for chart to be rendered
    open_column_picker
    # expect checkbox to still be unchecked
    expect(page).not_to have_checked_field("column-picker-valid_count")
    expect(page).not_to have_selector("th.col-valid_count", visible: true)
  end

  it "closes the column picker on Escape and on a click outside" do
    open_column_picker
    expect(page).to have_css(".column-picker__search")
    find(".column-picker__search").send_keys(:escape)
    expect(page).to have_no_css(".column-picker__menu")

    open_column_picker
    expect(page).to have_css(".column-picker__search")
    find("#page_title").click
    expect(page).to have_no_css(".column-picker__menu")
  end

  def open_column_picker
    find(".column-picker summary").click
  end

  def close_column_picker
    find(".column-picker summary").click
  end

  def get_legend_item(name)
    page.evaluate_script("Chartkick.charts['chart-1'].chart.legend.legendItems.find(x => x.text === '#{name}')")
  end

  def get_legend_item_hitbox(name)
    legend_item = get_legend_item(name)
    page.evaluate_script("Chartkick.charts['chart-1'].chart.legend.legendHitBoxes[#{legend_item["datasetIndex"]}]")
  end
end
