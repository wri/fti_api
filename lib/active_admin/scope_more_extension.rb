# frozen_string_literal: true

module ActiveAdmin
  # Ends scope bars with a "More" dropdown (active_admin/resource/_scope_more, scope_overflow.js)
  module ScopeMoreExtension
    # with fewer scopes More would take as much room as it saves
    MIN_SCOPES = 3

    def build(scopes, options = {})
      super
      children.each do |bar|
        next if bar.children.size < MIN_SCOPES

        within(bar) { text_node helpers.render("active_admin/resource/scope_more") }
      end
    end
  end
end
