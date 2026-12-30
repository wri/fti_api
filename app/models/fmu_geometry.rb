# frozen_string_literal: true

# == Schema Information
#
# Table name: fmu_geometries
#
#  id                :bigint           not null, primary key
#  fmu_id            :integer          not null
#  geojson           :jsonb
#  geometry          :geometry         geometry, 0
#  centroid          :geometry         geometry, 0
#  source_properties :jsonb
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#

# Only the shape is stored in geojson; feature properties are computed at read time by FmuProperties.
# Attributes that came with an imported shape are kept apart in source_properties.
class FmuGeometry < ApplicationRecord
  include ReloadsGeneratedColumns

  DERIVED_PROPERTY_KEYS = (FmuProperties::KEYS + %w[centroid]).freeze

  has_paper_trail skip: %i[geometry centroid source_properties]

  belongs_to :fmu, -> { with_deleted }, inverse_of: :fmu_geometry, touch: true

  # blank values ("", [], {}, false) mean no shape
  def self.parse_geojson(value)
    value = JSON.parse(value) if value.is_a?(String)
    value = value.deep_stringify_keys if value.is_a?(Hash)
    value.presence
  rescue JSON::ParserError
    value.presence
  end

  def self.normalize_geojson(value)
    value = parse_geojson(value)
    return value unless feature?(value)

    {"type" => "Feature", "geometry" => value["geometry"], "properties" => {}}
  end

  def self.feature?(value) = value.is_a?(Hash) && value["type"] == "Feature"

  def geojson=(value)
    value = self.class.parse_geojson(value)
    normalized = self.class.normalize_geojson(value)
    assign_source_properties(value, shape_changed: normalized != geojson)
    super(normalized)
  end

  # for records never saved, like reified versions; mirrors the generated column expressions
  def compute_generated_columns
    return self if geojson.nil?

    computed = self.class.unscoped
      .from(self.class.sanitize_sql_array(["(SELECT ?::jsonb AS geojson) AS fmu_geometries", geojson.to_json]))
      .select("ST_GeomFromGeoJSON(geojson -> 'geometry') AS geometry", "ST_Centroid(ST_GeomFromGeoJSON(geojson -> 'geometry')) AS centroid")
      .take
    self.geometry = computed.geometry
    self.centroid = computed.centroid
    clear_attribute_changes(%w[geometry centroid])
    self
  end

  def bbox
    return nil if geometry.nil?

    bbox = RGeo::Cartesian::BoundingBox.create_from_geometry(geometry)
    [bbox.min_x, bbox.min_y, bbox.max_x, bbox.max_y]
  end

  private

  # a re-assigned shape without attributes keeps the ones it was imported with; a new shape replaces them
  def assign_source_properties(value, shape_changed:)
    imported = (value["properties"].except(*DERIVED_PROPERTY_KEYS) if self.class.feature?(value) && value["properties"].is_a?(Hash))
    self.source_properties = imported.presence if imported.present? || shape_changed
  end
end
