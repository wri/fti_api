# frozen_string_literal: true

module V1
  class GovDocumentsController < APIController
    prepend_before_action :record_not_found, unless: -> { GovDocument.country_pages_enabled? }
    skip_before_action :authenticate, only: [:index, :show]
    load_and_authorize_resource class: "GovDocument"
  end
end
