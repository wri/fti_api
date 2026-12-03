# frozen_string_literal: true

module ActiveAdmin
  # Renders the column picker (active_admin/resource/_column_picker, column_picker.js) in the index table tools
  module ColumnPickerExtension
    module DSL
      # page: key of the saved choice in localStorage, default_columns: columns shown until changed, all when nil
      def column_picker(page: nil, default_columns: nil)
        config.column_picker = {page:, default_columns:}.compact
      end
    end

    module Resource
      attr_accessor :column_picker
    end

    module IndexPage
      def any_table_tools?
        super || !active_admin_config.try(:column_picker).nil?
      end

      def build_batch_actions_selector
        super
        options = active_admin_config.try(:column_picker)
        text_node helpers.render("active_admin/resource/column_picker", **options) if options
      end
    end
  end
end
