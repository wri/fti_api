# frozen_string_literal: true

module ActiveAdmin
  # Ends every scope bar with a "More" dropdown (active_admin/resource/_scope_more, scope_overflow.js)
  module ScopeMoreExtension
    def build(scopes, options = {})
      super
      children.each do |bar|
        within(bar) { text_node helpers.render("active_admin/resource/scope_more") }
      end
    end
  end
end
