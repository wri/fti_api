class MakeProtectedAreaGeometryGenerated < ActiveRecord::Migration[8.0]
  def up
    change_table :protected_areas, bulk: true do |t|
      t.remove :centroid, type: :st_point
      t.remove :geometry, type: :geometry
    end
    change_table :protected_areas, bulk: true do |t|
      t.virtual :geometry, type: :geometry, limit: {srid: 0, type: "geometry"}, as: "ST_GeomFromGeoJSON(geojson -> 'geometry')", stored: true
      t.virtual :centroid, type: :st_point, as: "ST_Centroid(ST_GeomFromGeoJSON(geojson -> 'geometry'))", stored: true
      t.index :geometry, using: :gist
    end
  end

  def down
    change_table :protected_areas, bulk: true do |t|
      t.remove :centroid, type: :st_point
      t.remove :geometry, type: :geometry
    end
    add_column :protected_areas, :geometry, :geometry
    execute "UPDATE protected_areas SET geometry = ST_GeomFromGeoJSON(geojson -> 'geometry')"
    change_table :protected_areas, bulk: true do |t|
      t.virtual :centroid, type: :st_point, as: "ST_Centroid(geometry)", stored: true
      t.index :geometry, using: :gist
    end
  end
end
