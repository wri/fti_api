require "rails_helper"

# Base specs for admin default actions are done in active_admin_spec.rb
RSpec.describe Admin::ProducerDocumentsDashboardsController, type: :controller do
  let(:admin) { create(:admin) }

  render_views

  before(:all) do
    travel_to 3.days.ago do
      create_list(:operator_document_country, 2)
      create_list(:operator_document_fmu, 2)
    end

    travel_to 2.days.ago do
      create_list(:operator_document_fmu, 2)
    end

    Country.find_each do |country|
      OperatorDocumentStatistic.generate_for_country_and_day(country.id, 3.days.ago.to_date, true)
      OperatorDocumentStatistic.generate_for_country_and_day(country.id, 2.days.ago.to_date, true)
    end
  end

  before { sign_in admin }

  describe "GET index" do
    subject { get :index }

    it { is_expected.to be_successful }
  end

  describe "GET index with all countries filter" do
    before { get :index, params: {q: {by_country: "null"}} }

    it "keeps the all countries option selected" do
      doc = response.parsed_body
      selected = doc.css("#q_by_country option[selected]")
      expect(selected.pluck("value")).to eq(["null"])
      expect(selected.map { |option| option.text.squish }).to eq(["All Countries"])
    end
  end

  describe "GET index with more rows than a page" do
    before do
      OperatorDocumentStatistic.generate_for_country_and_day(nil, 3.days.ago.to_date, true)
      OperatorDocumentStatistic.generate_for_country_and_day(nil, 2.days.ago.to_date, true)
      get :index, params: {per_page: 1}
    end

    it "pages the table but charts all dates" do
      expect(response.parsed_body.css(".index_table tbody tr").size).to eq(1)
      expect(chart_dates(response.body)).to contain_exactly(3.days.ago.to_date.to_s, 2.days.ago.to_date.to_s)
    end
  end

  describe "GET index with .csv format" do
    before do
      get :index, format: "csv"
    end

    it("returns CSV file") do
      expect(response).to have_http_status(:success)
      expect(response.header["Content-Type"]).to include("text/csv")
    end
  end
end
