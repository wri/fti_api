# frozen_string_literal: true

module ActiveAdmin
  # Renders an `index_chart do ... end` block above the index table tools, outside the table
  module IndexChartExtension
    module DSL
      def index_chart(&block)
        config.index_chart = block
      end
    end

    module Resource
      attr_accessor :index_chart
    end

    module IndexPage
      def main_content
        chart = active_admin_config.try(:index_chart)
        instance_exec(&chart) if chart && items_in_collection?
        super
      end
    end
  end
end
