require "rails_helper"

RSpec.describe CombinedVersion, versioning: true do
  let(:moved_geojson) do
    {
      "type" => "Feature",
      "geometry" => {"type" => "Polygon", "coordinates" => [[[10.0, 0.0], [11.0, 0.0], [11.0, 1.0], [10.0, 1.0], [10.0, 0.0]]]},
      "properties" => {}
    }
  end

  let!(:fmu) { create(:fmu, :geojson_no_props, name: "Old name") }
  let!(:original_geometry) { fmu.reload.geojson["geometry"] }

  def change_fmu(name: fmu.name, geojson: nil)
    travel 1.minute
    fmu.reload
    fmu.name = name
    fmu.geojson = geojson if geojson
    fmu.save!
  end

  def combined_versions = described_class.build_for(fmu.reload)

  describe ".build_for" do
    it "starts with the create version when there is one" do
      change_fmu(name: "New name")

      expect(combined_versions.first).not_to be_before_history
      expect(combined_versions.first.event).to eq("create")
    end

    it "starts with an entry for the state before the oldest version when history began later" do
      older = PaperTrail.request(enabled: false) { create(:fmu, name: "Before history") }
      travel 1.minute
      older.reload.update!(name: "Recorded")

      first, recorded = described_class.build_for(older.reload)

      expect(first).to be_before_history
      expect(first.next).to equal(recorded)
      expect(recorded.previous).to equal(first)
      expect(first.next.reify(older).name).to eq("Before history")
    end
  end

  describe "geometry versions" do
    it "groups an fmu edit and a geometry change by the same author into one entry" do
      change_fmu(name: "New name", geojson: moved_geojson)

      latest = combined_versions.last
      expect(latest.parent_version).to be_present
      expect(latest.geometry_version).to be_present
      expect(latest.changeset.keys).to include("name", "geojson")
    end

    it "does not join a change to an entry past another author's entry" do
      travel 1.minute
      PaperTrail.request(whodunnit: "1") { fmu.reload.update!(name: "First name") }
      travel 3.seconds
      PaperTrail.request(whodunnit: "2") { fmu.reload.update!(name: "Second name") }
      travel 2.seconds
      PaperTrail.request(whodunnit: "1") { fmu.reload.update!(geojson: moved_geojson) }

      expect(combined_versions.last(3).map { |v| [v.whodunnit, v.changeset.keys] }).to eq(
        [["1", ["name"]], ["2", ["name"]], ["1", ["geojson"]]]
      )
    end

    it "shows a geometry-only change as its own entry" do
      change_fmu(geojson: moved_geojson)

      latest = combined_versions.last
      expect(latest.parent_version).to be_nil
      expect(latest.event).to eq("update")
      expect(latest.changeset.keys).to eq(["geojson"])
    end

    it "reifies the geometry before the change without touching the live record" do
      change_fmu(name: "New name", geojson: moved_geojson)

      resource = combined_versions.last.reify(fmu)

      expect(resource.name).to eq("Old name")
      expect(resource.geojson["geometry"]).to eq(original_geometry)
      expect(fmu.reload.geojson["geometry"]).to eq(moved_geojson["geometry"])
      expect(FmuGeometry.where(fmu_id: fmu.id).count).to eq(1)
    end

    it "reifies the geometry that was current at an entry without its own geometry change" do
      change_fmu(name: "New name")
      change_fmu(geojson: moved_geojson)

      name_change, _geometry_change = combined_versions.last(2)

      expect(name_change.reify(fmu).geojson["geometry"]).to eq(original_geometry)
    end

    it "reifies the fmu attributes as they were before a geometry-only entry" do
      change_fmu(name: "New name")
      change_fmu(name: "Newer name")
      change_fmu(geojson: moved_geojson)

      expect(combined_versions.last.reify(fmu).name).to eq("Newer name")
    end

    it "reifies a geometry-only entry that adds the first shape to an fmu" do
      fmu_without_shape = create(:fmu, geojson: nil, name: "No shape")
      travel 1.minute
      fmu_without_shape.reload.update!(geojson: moved_geojson)

      resource = described_class.build_for(fmu_without_shape.reload).last.reify(fmu_without_shape)

      expect(resource.name).to eq("No shape")
      expect(resource.geojson).to be_nil
    end

    it "reifies a geometry with its centroid and bbox for the map" do
      original_centroid = [fmu.reload.centroid.x, fmu.centroid.y]
      original_bbox = fmu.bbox
      change_fmu(geojson: moved_geojson)

      resource = combined_versions.last.reify(fmu)

      expect([resource.centroid.x, resource.centroid.y]).to eq(original_centroid)
      expect(resource.bbox).to eq(original_bbox)
    end
  end

  describe "translated attributes" do
    let!(:operator) { create(:operator, details: "A") }

    def change_operator(**attributes)
      travel 1.minute
      operator.reload.update!(**attributes)
    end

    def previews = described_class.build_for(operator.reload).filter_map { |v| v.next&.reify(operator) }

    it "previews each version with the translations as they were after it" do
      change_operator(details: "B")
      change_operator(website: "https://example.com")
      change_operator(details: "C")

      expect(previews.map(&:details)).to eq(%w[A B B])
    end

    it "previews a translated attribute a version still holds from it, as from before the attribute's translation history" do
      change_operator(website: "https://example.com")
      website_version = operator.versions.last
      website_version.update_columns(object: website_version.object.merge("details" => "Before translation history"))

      expect(previews.map(&:details)).to eq(["Before translation history"])
    end

    it "finds the translation versions of an STI subclass record" do
      document = create(:required_operator_document_fmu, explanation: "Old explanation")
      travel 1.minute
      document.reload.update!(explanation: "New explanation")

      latest = described_class.build_for(document.reload).last

      expect(latest.changeset).to include("explanation (en)" => ["Old explanation", "New explanation"])
      expect(latest.next).to be_nil
      expect(described_class.build_for(document).second_to_last.next.reify(document).explanation).to eq("Old explanation")
    end

    it "previews the other locales from their own translation versions" do
      original_fr = operator.translation_for(:fr).details
      change_operator(website: "https://example.com")
      I18n.with_locale(:fr) { change_operator(details: "Fr B") }

      expect(previews.map { |p| p.translation_for(:fr).details }).to eq([original_fr, original_fr])
      expect(previews.map(&:details)).to eq(%w[A A])
    end
  end
end
