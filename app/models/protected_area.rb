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
class ProtectedArea < ApplicationRecord
  include EsriShapefileUpload
  include ReloadsGeneratedColumns

  belongs_to :country

  validates :wdpa_pid, presence: true
  validates :name, presence: true
  validates :geojson, presence: true
  validates :geojson, geojson: true

  def geojson=(value)
    geojson = case value
    when String
      ActiveSupport::JSON.decode(value)
    when Hash
      value.with_indifferent_access
    else
      value
    end
    if geojson.present? && geojson["type"] != "Feature"
      geojson = {
        type: "Feature",
        geometry: geojson
      }
    elsif geojson.present?
      # only the shape is kept, not the attributes of an uploaded shapefile
      geojson = geojson.slice("type", "geometry").merge("properties" => {})
    end
    super(geojson)
  end

  def bbox
    return nil if geometry.nil?

    bbox = RGeo::Cartesian::BoundingBox.create_from_geometry(geometry)
    [bbox.min_x, bbox.min_y, bbox.max_x, bbox.max_y]
  end
end
