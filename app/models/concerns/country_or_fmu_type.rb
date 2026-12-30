# frozen_string_literal: true

# STI types that are either country- or FMU-specific, labelled from activerecord.enums.<model>.types,
# falling back to the operator document labels
module CountryOrFmuType
  extend ActiveSupport::Concern

  class_methods do
    def type_label(type)
      scope = type.to_s[/Country|Fmu/]&.downcase
      return unless scope

      I18n.t(:"activerecord.enums.#{base_class.model_name.i18n_key}.types.#{scope}", default: :"activerecord.enums.operator_document.types.#{scope}")
    end

    def type_options
      self::STI_TYPES.map { |type| [type_label(type), type] }
    end
  end
end
