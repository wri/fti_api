class DropUnusedPostgresExtensions < ActiveRecord::Migration[8.1]
  EXTENSIONS = %w[
    postgis_tiger_geocoder
    postgis_topology
    address_standardizer_data_us
    address_standardizer
    fuzzystrmatch
    citext
  ].freeze

  def up
    EXTENSIONS.each { |name| disable_extension name }
    # the schemas are not extension members, so DROP EXTENSION leaves them behind
    execute "DROP SCHEMA IF EXISTS tiger_data, tiger, topology"
  end

  def down
    EXTENSIONS.reverse_each { |name| enable_extension name }
  end
end
