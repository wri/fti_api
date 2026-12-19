# frozen_string_literal: true

module ActiveAdmin
  # Translated enum labels in index columns and show rows (CSV export keeps raw values)
  module EnumFormatExtension
    def format_attribute(resource, attr)
      klass = resource.class
      if (attr.is_a?(Symbol) || attr.is_a?(String)) && klass.respond_to?(:human_enum_name) && klass.defined_enums.key?(attr.to_s)
        return klass.human_enum_name(attr, resource.public_send(attr))
      end

      super
    end
  end
end
