class DropTigerGeocoderAndTopologyExtensions < ActiveRecord::Migration[8.1]
  def up
    disable_extension "postgis_tiger_geocoder"
    disable_extension "postgis_topology"
    # the schemas are not extension members, so DROP EXTENSION leaves them behind
    execute "DROP SCHEMA IF EXISTS tiger_data, tiger, topology"
  end

  def down
    enable_extension "postgis_topology"
    enable_extension "postgis_tiger_geocoder"
  end
end
