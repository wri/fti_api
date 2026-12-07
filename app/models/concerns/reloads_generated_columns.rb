# frozen_string_literal: true

# TODO: Rails reads generated columns back on insert only; remove once on a release with rails/rails#48628
module ReloadsGeneratedColumns
  extend ActiveSupport::Concern

  included do
    after_update :reload_generated_columns, if: :saved_changes?
  end

  private

  def reload_generated_columns
    names = self.class.columns.select(&:virtual?).map(&:name)
    generated = self.class.unscoped.select(*names).find(id)
    names.each { |name| self[name] = generated[name] }
    clear_attribute_changes(names)
  end
end
