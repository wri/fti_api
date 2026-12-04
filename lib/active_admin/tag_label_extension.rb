# frozen_string_literal: true

module ActiveAdmin
  # activeadmin_addons tag_column/tag_row: enum labels via human_enum_name (STI-aware), passed as label so status_tag doesn't titleize them
  module TagLabelExtension
    def append_tag
      return super if options[:interactive] || !human_enum?

      context.status_tag(data, label: model.class.human_enum_name(attribute, data))
    end

    private

    def human_enum?
      model.class.respond_to?(:human_enum_name) && model.class.defined_enums.key?(attribute.to_s)
    end
  end
end
