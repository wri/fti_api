# frozen_string_literal: true

# public table owned by postgis, dumping it makes schema load fail on drop
::ActiveRecord::SchemaDumper.ignore_tables |= %w[spatial_ref_sys]
