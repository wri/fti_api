# == Schema Information
#
# Table name: protected_areas
#
#  id         :bigint           not null, primary key
#  country_id :bigint           not null
#  name       :string           not null
#  wdpa_pid   :string           not null
#  geojson    :jsonb            not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  geometry   :geometry         geometry, 0
#  centroid   :geometry         point, 0
#
require "rails_helper"

RSpec.describe ProtectedArea, type: :model do
  subject(:protected_area) { build(:protected_area) }

  it "is valid with valid attributes" do
    expect(protected_area).to be_valid
  end

  describe "Validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:wdpa_pid) }
    it { is_expected.to validate_presence_of(:geojson) }
  end

  describe "generated geometry" do
    let(:square) do
      {type: "Feature", geometry: {type: "Polygon", coordinates: [[[10, 0], [11, 0], [11, 1], [10, 1], [10, 0]]]}}
    end

    it "stores the geometry and centroid computed from the geojson" do
      protected_area = create(:protected_area).reload

      expect(protected_area.geometry).to be_present
      expect(protected_area.centroid).to be_present
    end

    it "has the generated geometry and centroid in memory right after an update" do
      protected_area = create(:protected_area)
      protected_area.update!(geojson: square)

      expect(protected_area.bbox).to eq([10, 0, 11, 1])
      expect([protected_area.centroid.x, protected_area.centroid.y]).to eq([10.5, 0.5])
      expect(protected_area.changed).to be_empty
    end
  end

  it "keeps only the shape of a feature, without its attributes" do
    protected_area.geojson = {"type" => "Feature", "geometry" => {"type" => "Point", "coordinates" => [10, 0]}, "properties" => {"NAME" => "Lobeke"}, "id" => 5}

    expect(protected_area.geojson).to eq("type" => "Feature", "geometry" => {"type" => "Point", "coordinates" => [10, 0]}, "properties" => {})
  end
end
