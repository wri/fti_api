# frozen_string_literal: true

require "rails_helper"

RSpec.describe Admin::FmusController, type: :controller do
  render_views

  before { sign_in create(:admin) }

  describe "downloading shapefiles of the listed FMUs" do
    let(:country) { create(:country) }
    let!(:free_fmu) { create(:fmu_geojson, name: "Free", country: country) }
    let!(:other_free_fmu) { create(:fmu_geojson, name: "Other free") }
    let!(:taken_fmu) { create(:fmu_geojson, name: "Taken", country: country) }
    let!(:deleted_fmu) { create(:fmu_geojson, name: "Deleted").tap(&:destroy) }

    before do
      FmuOperator.where(fmu: [free_fmu, other_free_fmu]).delete_all
      create(:fmu_operator, fmu: taken_fmu, current: true) unless taken_fmu.reload.fmu_operator
      allow(ShapefileService).to receive(:generate_shapefile) do |fmus|
        @downloaded = fmus.to_a
        "zip"
      end
    end

    it "links to the download with the current filters and tab" do
      get :index, params: {scope: "filter_by_free_aa", q: {country_id_eq: country.id}}

      link = response.parsed_body.at_css("#title_bar a[href*='download_filtered_shapefiles']")
      expect(Rack::Utils.parse_nested_query(URI(link["href"]).query)).to eq("scope" => "filter_by_free_aa", "q" => {"country_id_eq" => country.id.to_s})
    end

    it "exports the same FMUs as the table lists" do
      {
        {} => [free_fmu, other_free_fmu, taken_fmu],
        {scope: "filter_by_free_aa"} => [free_fmu, other_free_fmu],
        {scope: "filter_by_free_aa", q: {country_id_eq: country.id}} => [free_fmu],
        {scope: "archived"} => [deleted_fmu]
      }.each do |params, fmus|
        get :download_filtered_shapefiles, params: params

        expect(response).to be_successful
        expect(@downloaded).to match_array(fmus), "wrong FMUs for #{params}: #{@downloaded.map(&:name)}"
      end
    end
  end
end
