# frozen_string_literal: true

# Header of the classic admin design (AdminDesignHelper): logo and menu in a top bar
class ClassicAdminHeader < ActiveAdmin::Views::Header
  include Rails.application.routes.url_helpers

  def build(namespace, menu) # rubocop:disable Metrics/AbcSize
    div class: "c-nav" do
      div class: "logo" do
        div do
          image_tag(image_url("logo.svg"))
        end
        div class: "env env-#{Rails.env}" do
          Rails.env.humanize
        end
      end
      div class: "list" do
        ul do
          li do
            text_node content_tag "a", t("active_admin.menu.dashboard.dashboard")
            ul do
              li { link_to t("active_admin.menu.dashboard.start_page"), admin_dashboard_path }
              li { link_to t("active_admin.menu.dashboard.producer_documents_dashboard"), admin_producer_documents_dashboards_path }
              li { link_to t("active_admin.menu.dashboard.observation_reports_dashboard"), admin_observation_reports_dashboards_path }
              li { link_to t("active_admin.menu.dashboard.observations_dashboard"), admin_observations_dashboards_path }
            end
          end
        end

        ul do
          li do
            text_node content_tag "a", t("active_admin.menu.independent_monitoring.independent_monitoring")
            ul do
              li { link_to t("active_admin.menu.independent_monitoring.monitors"), admin_monitors_path }
              li { link_to t("active_admin.menu.independent_monitoring.observations"), admin_observations_path }
              li { link_to t("active_admin.menu.independent_monitoring.reports"), admin_observation_reports_path }
              li { link_to t("active_admin.menu.independent_monitoring.evidence"), admin_evidences_path }
              li do
                text_node content_tag "a", t("active_admin.menu.independent_monitoring.settings.settings"), class: "-with-children"
                ul do
                  li { link_to t("active_admin.menu.independent_monitoring.settings.categories"), admin_categories_path }
                  li { link_to t("active_admin.menu.independent_monitoring.settings.subcategories"), admin_subcategories_path }
                  li { link_to t("active_admin.menu.independent_monitoring.settings.severities"), admin_severities_path }
                  li { link_to t("active_admin.menu.independent_monitoring.settings.laws"), admin_laws_path }
                  li { link_to t("active_admin.menu.independent_monitoring.settings.government_entities"), admin_governments_path }
                  li { link_to t("active_admin.menu.independent_monitoring.settings.species"), admin_species_index_path }
                end
              end
            end
          end
        end

        ul do
          li do
            text_node content_tag "a", t("active_admin.menu.private_sector.private_sector")
            ul do
              li { link_to t("active_admin.menu.private_sector.holdings"), admin_holdings_path }
              li { link_to t("active_admin.menu.private_sector.producers"), admin_producers_path }
              li { link_to t("active_admin.menu.private_sector.sawmills"), admin_sawmills_path }
              li { link_to t("active_admin.menu.private_sector.document_categories"), admin_required_operator_document_groups_path }
              li { link_to t("active_admin.menu.private_sector.required_documents"), admin_required_operator_documents_path }
              li do
                text_node content_tag "a", t("active_admin.menu.private_sector.producer_documents.producer_documents"), class: "-with-children"
                ul do
                  li { link_to t("active_admin.menu.private_sector.producer_documents.producer_documents"), admin_operator_documents_path }
                  li { link_to t("active_admin.menu.private_sector.producer_documents.producer_documents_history"), admin_operator_document_histories_path }
                end
              end
              li { link_to t("active_admin.menu.private_sector.annexes"), admin_operator_document_annexes_path }
              li do
                text_node content_tag "a", t("active_admin.menu.private_sector.settings.settings"), class: "-with-children"
                ul do
                  li { link_to t("active_admin.menu.private_sector.settings.countries"), admin_countries_path }
                  li { link_to t("active_admin.menu.private_sector.settings.protected_areas"), admin_protected_areas_path }
                  li { link_to t("active_admin.menu.private_sector.settings.fmus"), admin_fmus_path }
                  li { link_to t("active_admin.menu.private_sector.settings.fmu_allocations"), admin_fmu_operators_path }
                end
              end
            end
          end
        end

        ul do
          li do
            text_node content_tag "a", t("active_admin.menu.government_sector.government_sector")
            ul do
              li { link_to t("active_admin.menu.government_sector.required_document_group"), admin_required_gov_document_groups_path }
              li { link_to t("active_admin.menu.government_sector.required_documents"), admin_required_gov_documents_path }
              li { link_to t("active_admin.menu.government_sector.documents"), admin_gov_documents_path }
              li { link_to t("active_admin.menu.government_sector.links"), admin_country_links_path }
              li { link_to t("active_admin.menu.government_sector.vpas"), admin_country_vpas_path }
            end
          end
        end

        ul do
          li do
            text_node content_tag "a", t("active_admin.menu.static_content.static_content")
            ul do
              li { link_to t("active_admin.menu.static_content.newsletters"), admin_newsletters_path }
              li { link_to t("active_admin.menu.static_content.pages"), admin_pages_path }
              li { link_to t("active_admin.menu.static_content.partners"), admin_partners_path }
              li { link_to t("active_admin.menu.static_content.donors"), admin_donors_path }
              li do
                text_node content_tag "a", t("active_admin.menu.static_content.help_page.help_page"), class: "-with-children"
                ul do
                  li { link_to t("active_admin.menu.static_content.help_page.faqs"), admin_faqs_path }
                  li { link_to t("active_admin.menu.static_content.help_page.how_tos"), admin_how_tos_path }
                  li { link_to t("active_admin.menu.static_content.help_page.tools"), admin_tools_path }
                  li { link_to t("active_admin.menu.static_content.help_page.tutorials"), admin_tutorials_path }
                  li { link_to t("active_admin.menu.static_content.help_page.uploaded_documents"), admin_uploaded_documents_path }
                end
              end
            end
          end
        end

        ul do
          li do
            text_node content_tag "a", t("active_admin.menu.user_management.user_management")
            ul do
              li { link_to t("active_admin.menu.user_management.users"), admin_users_path }
              li { link_to t("active_admin.menu.user_management.access_control"), admin_access_control_path }
              li do
                text_node content_tag "a", t("active_admin.menu.user_management.notifications.notifications"), class: "-with-children"
                ul do
                  li { link_to t("active_admin.menu.user_management.notifications.notification_groups"), admin_notification_groups_path }
                  li { link_to t("active_admin.menu.user_management.notifications.notifications"), admin_notifications_path }
                end
              end
            end
          end
        end
      end
    end

    current_user = @arbre_context.assigns[:current_user]
    div class: "c-nav user-nav" do
      div class: "list" do
        ul class: "global-search-trigger" do
          li do
            button type: "button", class: "global-search-open", "aria-label": t("active_admin.global_search.button") do
              text_node '<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><circle cx="7" cy="7" r="4.5" fill="none" stroke="currentColor" stroke-width="1.6"/><path d="M10.5 10.5L14 14" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>'.html_safe
              span t("active_admin.global_search.button"), class: "global-search-open__label"
              kbd "#{shortcut_modifier} K", class: "global-search-open__shortcut"
            end
          end
        end
        ul do
          li do
            a class: "user-menu-toggle", title: current_user.email do
              span current_user.email.first.upcase, class: "avatar"
            end
            ul do
              li class: "menu-section" do
                link_to current_user.email, admin_user_path(current_user.id), class: "menu-user"
              end
              li class: "menu-label" do
                text_node t("active_admin.menu.language.language")
              end
              %i[en fr es].each do |locale|
                li do
                  link_to t("locales.#{locale}"), admin_dashboard_change_language_path(locale: locale), method: :post,
                    class: (I18n.locale == locale) ? "current" : nil
                end
              end
              if helpers.admin_design_switchable?
                li class: "menu-section" do
                  link_to t("active_admin.admin_design.use_sidebar"), "#", "data-admin-design": "sidebar"
                end
              end
              li class: "menu-section" do
                link_to t("active_admin.menu.logout"), destroy_user_session_path, class: "logout"
              end
            end
          end
        end
      end
    end

    menu_label = I18n.t("active_admin.shared.menu")
    button type: "button", class: "nav-toggle", title: menu_label, "aria-label": menu_label, "aria-expanded": "false" do
      text_node <<~SVG.html_safe
        <svg class="nav-toggle__open" viewBox="0 0 16 16" width="18" height="18" aria-hidden="true"><path d="M2 4h12M2 8h12M2 12h12" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>
        <svg class="nav-toggle__close" viewBox="0 0 16 16" width="18" height="18" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>
      SVG
    end

    global_search_dialog
    text_node helpers.render("active_admin/confirm_dialog")
  end

  protected

  # the classic stylesheet and scripts target the class of the header it was before
  def default_class_name
    "custom_admin_header"
  end

  private

  def global_search_dialog
    dialog id: "global-search", class: "global-search", title: t("active_admin.global_search.button"), "data-url": admin_global_search_path do
      input type: "search",
        class: "global-search__input",
        placeholder: t("active_admin.global_search.placeholder"),
        autocomplete: "off",
        "aria-label": t("active_admin.global_search.placeholder")
      div class: "global-search__results"
      para t("active_admin.global_search.no_results"), class: "global-search__empty", hidden: true
      div t("active_admin.global_search.help", modifier: shortcut_modifier), class: "global-search__help"
      text_node helpers.render("admin/global_search/templates")
    end
  end

  def shortcut_modifier
    helpers.request.user_agent.to_s.match?(/Mac|iPhone|iPad/) ? "⌘" : "Ctrl"
  end
end
