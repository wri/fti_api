require "open3"
require "zip"

class ShapefileService
  class Error < StandardError; end

  # Generate a zipped shapefile from a collection of objects that respond to the `geometry` method
  # The `geometry` method should return an RGeo::Feature object
  def self.generate_shapefile(shapes)
    Dir.mktmpdir do |dir|
      shapes_name = (shapes.size == 1) ? shapes.first.name.gsub(/[\/\\:*?"<>|]/, "_") : "shapes"

      output, status = Open3.capture2e(
        "ogr2ogr", "-f", "ESRI Shapefile", "-a_srs", "EPSG:4326", "-nlt", "MULTIPOLYGON",
        File.join(dir, "#{shapes_name}.shp"), "/vsistdin/",
        stdin_data: feature_collection(shapes).to_json
      )
      raise Error, "ogr2ogr failed: #{output.truncate(500)}" unless status.success?

      zip_directory(dir)
    end
  end

  def self.feature_collection(shapes)
    features = shapes.map do |shape|
      {
        type: "Feature",
        properties: {id: shape.id, name: shape.name, operator: shape.operator&.name},
        geometry: RGeo::GeoJSON.encode(shape.geometry)
      }
    end
    {type: "FeatureCollection", features: features}
  end
  private_class_method :feature_collection

  def self.zip_directory(dir)
    Zip::OutputStream.write_buffer do |zip|
      Dir.children(dir).sort.each do |file|
        zip.put_next_entry(file)
        zip.write(File.binread(File.join(dir, file)))
      end
    end.string
  end
  private_class_method :zip_directory
end
