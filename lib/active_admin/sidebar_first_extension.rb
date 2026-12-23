# frozen_string_literal: true

module ActiveAdmin
  # Renders the sidebar before the content: right of it or, on narrow screens and index pages, above it.
  # The classic design (AdminDesignHelper) keeps its collapsible sidebar (CollapsibleSidebarExtension).
  module SidebarFirstExtension
    def build_page_content
      return super if skip_sidebar? || helpers.admin_design_classic?

      build_flash_messages
      div id: "active_admin_content", class: "with_sidebar" do
        sidebar sidebar_sections_for_action, id: "sidebar"
        build_main_content_wrapper
      end
    end
  end
end
