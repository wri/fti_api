require "rails_helper"

RSpec.describe ShapefileService do
  describe ".generate_shapefile" do
    let(:fmu1) { create(:fmu_geojson) }
    let(:fmu2) { create(:fmu_geojson) }

    def zip_file(content)
      Tempfile.new(["shapes", ".zip"], binmode: true).tap do |file|
        file.write(content)
        file.rewind
      end
    end

    it "returns a zip file with the shapefile components" do
      file_content = described_class.generate_shapefile([fmu1.reload, fmu2.reload])

      Zip::File.open(zip_file(file_content)) do |zip|
        expect(zip.map(&:name)).to match_array(%w[shapes.dbf shapes.prj shapes.shp shapes.shx])
      end
    end

    it "exports a shapefile that can be imported back" do
      fmu1.update!(name: "Forêt 09/025")
      file_content = described_class.generate_shapefile([fmu1.reload])

      imported = EsriShapefileUpload.geojson_from_file(zip_file(file_content).path)

      expect(imported["properties"]).to eq("id" => fmu1.id, "name" => "Forêt 09/025", "operator" => fmu1.operator&.name)
      expect(RGeo::GeoJSON.decode(imported["geometry"])).to eq(RGeo::GeoJSON.decode(RGeo::GeoJSON.encode(fmu1.geometry)))
    end

    it "raises when ogr2ogr fails" do
      allow(Open3).to receive(:capture2e).and_return(["some error", instance_double(Process::Status, success?: false)])

      expect { described_class.generate_shapefile([fmu1.reload]) }.to raise_error(ShapefileService::Error, /some error/)
    end
  end
end
