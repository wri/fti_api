require "rails_helper"

describe ObservationsImporter, type: :importer do
  let!(:country) { create(:country, iso: "DE", name: "Germany") }

  let(:importer_type) { "observations" }
  let(:uploaded_file) { fixture_file_upload("#{importer_type}/import_data.csv", Mime[:csv].to_s) }
  let(:importer) { FileDataImport::BaseImporter.build(importer_type, uploaded_file) }
  let(:observer) { create(:observer) }

  context "CSV" do
    it "returns right result" do
      importer.import observer_ids: [observer.id]

      expect(importer.results.to_json).to match_snapshot("importers/observations_importer", dynamic_attributes: %w[observer_ids])
      expect(importer.results.dig(1, :attributes, :record, :observer_ids)).to eq([observer.id])
    end
  end
end
