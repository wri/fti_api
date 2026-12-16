# frozen_string_literal: true

module ActiveAdmin
  # ActiveAdmin authorizes an update against the record as loaded, before the submitted attributes
  # are assigned. Checking again before saving stops scoped staff from moving a record out of their scope.
  module ReauthorizeOnSaveExtension
    def save_resource(object)
      authorize_resource!(object) if object.persisted?
      super
    end
  end
end
