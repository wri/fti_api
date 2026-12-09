require "rails_helper"

RSpec.describe Admin::FmusController, type: :controller, versioning: true do
  render_views

  let(:admin) { create(:admin) }

  before { sign_in admin }

  def page = response.parsed_body

  def sidebar = page.at_css("#version_info_sidebar_section")

  def shown_name = page.at_css(".row-name td").text

  def link_versions(text, scope = sidebar)
    scope.css("a").select { |a| a.text.strip == text }.map { |a| Rack::Utils.parse_query(URI(a["href"]).query)["version"] }
  end

  context "when the history starts after the record was created" do
    let!(:fmu) { PaperTrail.request(enabled: false) { create(:fmu, name: "Old name") } }

    before do
      travel 1.minute
      fmu.reload.update!(name: "Middle name")
      travel 1.minute
      fmu.reload.update!(name: "New name")
    end

    it "shows the record before its oldest recorded change as version 0" do
      get :show, params: {id: fmu.id, version: 0}

      expect(shown_name).to eq("Old name")
      expect(sidebar.text).to include("Before recorded history")
      expect(link_versions("Previous version")).to be_empty
      expect(link_versions("Next version")).to eq(["1"])
    end

    it "shows the recorded versions after it" do
      get :show, params: {id: fmu.id, version: 1}

      expect(shown_name).to eq("Middle name")
      expect(link_versions("Previous version")).to eq(["0"])
      expect(link_versions("Next version")).to eq([nil])
    end

    it "lists it last in the history table" do
      get :version_history, params: {id: fmu.id}

      last_row = page.css("tbody tr").last
      expect(last_row.text).to include("Before recorded history")
      expect(link_versions("View", last_row)).to eq(["0"])
    end
  end

  context "when the oldest version created the record" do
    let!(:fmu) { create(:fmu, name: "Old name") }

    before do
      travel 1.minute
      fmu.reload.update!(name: "New name")
    end

    it "has the create as version 0" do
      get :show, params: {id: fmu.id, version: 0}

      expect(shown_name).to eq("Old name")
      expect(sidebar.text).not_to include("Before recorded history")
    end

    it "shows the error panel for a version that does not exist" do
      get :show, params: {id: fmu.id, version: 5}

      expect(page.at_css("#main_content").text).to include("There is a problem with displaying this version.")
    end
  end

  context "when the history only has geometry changes" do
    let!(:fmu) { PaperTrail.request(enabled: false) { create(:fmu, :geojson_no_props, name: "Only shapes") } }
    let!(:original_coordinates) { fmu.reload.geojson.dig("geometry", "coordinates") }

    def shape(lng) = {"type" => "Feature", "geometry" => {"type" => "Point", "coordinates" => [lng, 1.0]}, "properties" => {}}

    def shown_coordinates = JSON.parse(page.at_css("#geojson_modal").text.strip.lines.last).dig("geometry", "coordinates")

    before do
      travel 1.minute
      fmu.reload.update!(geojson: shape(12.0))
      travel 1.minute
      fmu.reload.update!(geojson: shape(13.0))
    end

    it "previews each version" do
      get :show, params: {id: fmu.id, version: 1}

      expect(page.at_css("#main_content").text).not_to include("There is a problem")
      expect(shown_name).to eq("Only shapes")
      expect(shown_coordinates).to eq([12.0, 1.0])
    end

    it "shows the shape from before the oldest version" do
      get :show, params: {id: fmu.id, version: 0}

      expect(page.at_css("#main_content").text).not_to include("There is a problem")
      expect(shown_coordinates).to eq(original_coordinates)
    end
  end
end
