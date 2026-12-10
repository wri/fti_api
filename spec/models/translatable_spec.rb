require "rails_helper"

RSpec.describe Translatable, versioning: true do
  describe ".translates_with_versions" do
    let!(:operator) { create(:operator, details: "Old details") }

    def translation_versions = PaperTrail::Version.where(item_type: "Operator::Translation", item_id: operator.translation.id).order(:created_at, :id)

    it "versions translations on their own" do
      operator.update!(details: "New details")

      expect(translation_versions.last.object_changes["details"]).to eq(["Old details", "New details"])
      expect(translation_versions.last.reify.details).to eq("Old details")
    end

    it "keeps translated attributes out of the model's own versions" do
      operator.update!(details: "New details")
      operator.reload.update!(website: "https://example.com")

      operator.versions.each do |version|
        expect(version.object.to_h.keys).not_to include("details")
        expect(version.object_changes.to_h.keys).not_to include("details")
      end
      expect(operator.versions.last.object_changes.keys).to include("website")
    end

    it "requires has_paper_trail first, to have options to skip the translated attributes in" do
      model = Class.new(ApplicationRecord) { include Translatable }

      expect { model.translates_with_versions(:details) }.to raise_error(ArgumentError, /has_paper_trail before translates_with_versions/)
    end
  end
end
