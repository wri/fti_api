# frozen_string_literal: true

module ActiveAdmin
  # The applied filters section belongs to the classic design (AdminDesignHelper); the filters bar lists them otherwise
  module ClassicActiveSidebarExtension
    def sidebar_options
      options = super
      condition = options[:if]
      options.merge(if: -> { admin_design_classic? && instance_exec(&condition) })
    end
  end
end
