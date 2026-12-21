require "rails_helper"

module V1
  describe "Countries", type: :request do
    it_behaves_like "jsonapi-resources", Country, {
      show: {},
      pagination: {},
      sort: {
        attribute: :name,
        sequence: ->(i) { "#{i} name" }
      },
      filter: {
        filters: [
          {attributes: {is_active: true}},
          {attributes: {is_active: false}}
        ]
      }
    }

    describe "required gov documents" do
      let(:country) { create(:country) }
      let!(:gov_document) { create(:gov_document, :file, force_status: "doc_valid", country: country) }
      let(:path) { "/countries/#{country.id}?include=required-gov-documents.gov-documents" }

      def included_types
        (parsed_body[:included] || []).pluck(:type).uniq
      end

      def stub_country_pages(enabled)
        allow(GovDocument).to receive(:country_pages_enabled?).and_return(enabled)
      end

      context "when country pages are enabled" do
        before { stub_country_pages(true) }

        it "includes them with the documents" do
          get path

          expect(status).to eq(200)
          expect(included_types).to contain_exactly("required-gov-documents", "gov-documents")
        end
      end

      context "when country pages are disabled" do
        before { stub_country_pages(false) }

        it "leaves them out" do
          get path

          expect(status).to eq(200)
          expect(parsed_data[:relationships]).not_to have_key(:"required-gov-documents")
          expect(included_types).to be_empty
        end

        it "leaves them out of a country included through another resource" do
          operator = create(:operator, country: country)

          get "/operators/#{operator.id}?include=country.required-gov-documents.gov-documents"

          expect(status).to eq(200)
          expect(included_types).to eq(["countries"])
        end
      end

      it "does not serve a country cached while they were enabled" do
        allow(JSONAPI.configuration).to receive(:resource_cache).and_return(ActiveSupport::Cache::MemoryStore.new)

        stub_country_pages(true)
        get path
        expect(included_types).to include("gov-documents")

        stub_country_pages(false)
        get path
        expect(included_types).to be_empty
      end
    end
  end
end
