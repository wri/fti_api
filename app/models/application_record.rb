# frozen_string_literal: true

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  class << self
    # Label of an enum value from activerecord.attributes.<model>.<enum plural>.<value>,
    # the keys formtastic uses for enum selects; STI subclasses fall back to their parents' keys
    def human_enum_name(enum, value)
      return if value.blank?

      keys = lookup_ancestors.map { |klass| :"activerecord.attributes.#{klass.model_name.i18n_key}.#{enum.to_s.pluralize}.#{value}" }
      I18n.t(keys.shift, default: [*keys, value.to_s.humanize])
    end

    # [label, value] pairs for selects; database values for ransack filters, enum keys for forms
    def human_enum_options(enum, database_values: false)
      public_send(enum.to_s.pluralize).map { |key, db_value| [human_enum_name(enum, key), database_values ? db_value : key] }
    end
  end
end
