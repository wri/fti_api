# frozen_string_literal: true

module ActiveAdmin
  # Renders the sidebar left of the content; index pages can collapse it (collapsible_sidebar.js)
  module CollapsibleSidebarExtension
    COOKIE = "collapsed_sidebars"

    def build_page_content
      return super if skip_sidebar?

      build_flash_messages
      div id: "active_admin_content", class: helpers.class_names("with_sidebar", collapsed_sidebar: sidebar_collapsed?) do
        sidebar sidebar_sections_for_action, id: "sidebar" do
          build_sidebar_toggle if sidebar_collapsible?
        end
        build_main_content_wrapper
      end
    end

    private

    def build_sidebar_toggle
      span class: "sidebar_toggle_btn", title: I18n.t("active_admin.toggle_sidebar"), "data-resource": helpers.controller_name do
        span class: "chevron"
      end
    end

    def sidebar_collapsible?
      is_a?(Views::Pages::Index)
    end

    def sidebar_collapsed?
      sidebar_collapsible? && helpers.cookies[COOKIE].to_s.split("|").include?(helpers.controller_name)
    end
  end
end
