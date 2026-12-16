# frozen_string_literal: true

# Top bar (menu toggle, logo, user menu) and sidebar navigation below it (behaviour: side_nav.js). On wide screens the
# sidebar is a rail of icons with a panel of links per group, on narrow ones a drawer.
class CustomAdminHeader < ActiveAdmin::Views::Header
  include Rails.application.routes.url_helpers

  PINNED_COOKIE = "admin_nav_pinned"
  OPEN_GROUPS_COOKIE = "admin_nav_groups"

  # A link is shown when the user can read its subject (none: always, :admin: admins only), a group when any link is
  MENU = [
    {id: "dashboard", label: "dashboard.dashboard", icon: :dashboard, items: [
      {label: "dashboard.start_page", path: :admin_dashboard_path},
      {label: "dashboard.producer_documents_dashboard", path: :admin_producer_documents_dashboards_path, subject: "OperatorDocumentStatistic"},
      {label: "dashboard.observation_reports_dashboard", path: :admin_observation_reports_dashboards_path, subject: "ObservationReportStatistic"},
      {label: "dashboard.observations_dashboard", path: :admin_observations_dashboards_path, subject: "ObservationStatistic"}
    ]},
    {id: "independent_monitoring", label: "independent_monitoring.independent_monitoring", icon: :monitoring, items: [
      {label: "independent_monitoring.monitors", path: :admin_monitors_path, subject: "Observer"},
      {label: "independent_monitoring.observations", path: :admin_observations_path, subject: "Observation"},
      {label: "independent_monitoring.reports", path: :admin_observation_reports_path, subject: "ObservationReport"},
      {label: "independent_monitoring.evidence", path: :admin_evidences_path, subject: "ObservationDocument"},
      {id: "independent_monitoring.settings", label: "independent_monitoring.settings.settings", items: [
        {label: "independent_monitoring.settings.categories", path: :admin_categories_path, subject: "Category"},
        {label: "independent_monitoring.settings.subcategories", path: :admin_subcategories_path, subject: "Subcategory"},
        {label: "independent_monitoring.settings.severities", path: :admin_severities_path, subject: "Severity"},
        {label: "independent_monitoring.settings.laws", path: :admin_laws_path, subject: "Law"},
        {label: "independent_monitoring.settings.government_entities", path: :admin_governments_path, subject: "Government"},
        {label: "independent_monitoring.settings.species", path: :admin_species_index_path, subject: "Species"}
      ]}
    ]},
    {id: "private_sector", label: "private_sector.private_sector", icon: :private_sector, items: [
      {label: "private_sector.holdings", path: :admin_holdings_path, subject: "Holding"},
      {label: "private_sector.producers", path: :admin_producers_path, subject: "Operator"},
      {label: "private_sector.sawmills", path: :admin_sawmills_path, subject: "Sawmill"},
      {label: "private_sector.document_categories", path: :admin_required_operator_document_groups_path, subject: "RequiredOperatorDocumentGroup"},
      {label: "private_sector.required_documents", path: :admin_required_operator_documents_path, subject: "RequiredOperatorDocument"},
      {id: "private_sector.producer_documents", label: "private_sector.producer_documents.producer_documents", items: [
        {label: "private_sector.producer_documents.producer_documents", path: :admin_operator_documents_path, subject: "OperatorDocument"},
        {label: "private_sector.producer_documents.producer_documents_history", path: :admin_operator_document_histories_path, subject: "OperatorDocumentHistory"}
      ]},
      {label: "private_sector.annexes", path: :admin_operator_document_annexes_path, subject: "OperatorDocumentAnnex"},
      {id: "private_sector.settings", label: "private_sector.settings.settings", items: [
        {label: "private_sector.settings.countries", path: :admin_countries_path, subject: "Country"},
        {label: "private_sector.settings.protected_areas", path: :admin_protected_areas_path, subject: "ProtectedArea"},
        {label: "private_sector.settings.fmus", path: :admin_fmus_path, subject: "Fmu"},
        {label: "private_sector.settings.fmu_allocations", path: :admin_fmu_operators_path, subject: "FmuOperator"}
      ]}
    ]},
    {id: "government_sector", label: "government_sector.government_sector", icon: :government, items: [
      {label: "government_sector.required_document_group", path: :admin_required_gov_document_groups_path, subject: "RequiredGovDocumentGroup"},
      {label: "government_sector.required_documents", path: :admin_required_gov_documents_path, subject: "RequiredGovDocument"},
      {label: "government_sector.documents", path: :admin_gov_documents_path, subject: "GovDocument"},
      {label: "government_sector.links", path: :admin_country_links_path, subject: "CountryLink"},
      {label: "government_sector.vpas", path: :admin_country_vpas_path, subject: "CountryVpa"}
    ]},
    {id: "static_content", label: "static_content.static_content", icon: :static_content, items: [
      {label: "static_content.newsletters", path: :admin_newsletters_path, subject: "Newsletter"},
      {label: "static_content.pages", path: :admin_pages_path, subject: "Page"},
      {label: "static_content.partners", path: :admin_partners_path, subject: "Partner"},
      {label: "static_content.donors", path: :admin_donors_path, subject: "Donor"},
      {id: "static_content.help_page", label: "static_content.help_page.help_page", items: [
        {label: "static_content.help_page.faqs", path: :admin_faqs_path, subject: "Faq"},
        {label: "static_content.help_page.how_tos", path: :admin_how_tos_path, subject: "HowTo"},
        {label: "static_content.help_page.tools", path: :admin_tools_path, subject: "Tool"},
        {label: "static_content.help_page.tutorials", path: :admin_tutorials_path, subject: "Tutorial"},
        {label: "static_content.help_page.uploaded_documents", path: :admin_uploaded_documents_path, subject: "UploadedDocument"}
      ]}
    ]},
    {id: "user_management", label: "user_management.user_management", icon: :users, items: [
      {label: "user_management.users", path: :admin_users_path, subject: :admin},
      {id: "user_management.notifications", label: "user_management.notifications.notifications", items: [
        {label: "user_management.notifications.notification_groups", path: :admin_notification_groups_path, subject: "NotificationGroup"},
        {label: "user_management.notifications.notifications", path: :admin_notifications_path, subject: "Notification"}
      ]}
    ]}
  ].freeze

  ICONS = {
    dashboard: '<rect x="3" y="3" width="7" height="9" rx="1"/><rect x="14" y="3" width="7" height="5" rx="1"/><rect x="14" y="12" width="7" height="9" rx="1"/><rect x="3" y="16" width="7" height="5" rx="1"/>',
    monitoring: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    private_sector: '<rect x="3" y="7" width="18" height="13" rx="2"/><path d="M8 7V5a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2M3 13h18"/>',
    government: '<path d="M3 21h18M5 21V10M9 21V10M15 21V10M19 21V10M12 3 3 8h18z"/>',
    static_content: '<path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9z"/><path d="M14 3v6h6M8 13h8M8 17h6"/>',
    users: '<circle cx="9" cy="8" r="4"/><path d="M2 21a7 7 0 0 1 14 0M16 4a4 4 0 0 1 0 8M22 21a7 7 0 0 0-5-6.7"/>',
    menu: '<path d="M4 6h16M4 12h16M4 18h16"/>',
    pin: '<path d="M6 17l5-5-5-5M13 17l5-5-5-5"/>',
    logout: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9"/>'
  }.freeze

  def build(_namespace, _menu)
    add_class("is-nav-pinned") if pinned?
    @menu = visible_items(MENU)
    @current_path = current_menu_path

    build_top_bar
    aside id: "side-nav", class: "side-nav", "aria-label": t("active_admin.shared.menu"),
      "data-pin-label": pin_label(false), "data-unpin-label": pin_label(true) do
      nav class: "side-nav__menu" do
        @menu.each { |group| build_group(group) }
      end
    end
    div class: "side-nav__backdrop"
    global_search_dialog
    text_node helpers.render("active_admin/confirm_dialog")
  end

  private

  def build_top_bar
    div class: "top-bar" do
      label = t("active_admin.shared.menu")
      button type: "button", class: "nav-toggle", title: label, "aria-label": label, "aria-controls": "side-nav", "aria-expanded": "false" do
        text_node icon(:menu)
      end
      build_logo
      div class: "top-bar__actions" do
        build_global_search_trigger
        build_user_menu
        build_logout_link
      end
    end
  end

  def build_global_search_trigger
    button type: "button", class: "global-search-open", "aria-label": t("active_admin.global_search.button") do
      text_node '<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><circle cx="7" cy="7" r="4.5" fill="none" stroke="currentColor" stroke-width="1.6"/><path d="M10.5 10.5L14 14" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>'.html_safe
      span t("active_admin.global_search.button"), class: "global-search-open__label"
      kbd "#{shortcut_modifier} K", class: "global-search-open__shortcut"
    end
  end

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

  def build_logo
    a href: admin_dashboard_path, class: "nav-logo" do
      text_node image_tag(image_url("logo.svg"), alt: "Open Timber Portal")
      span Rails.env.humanize, class: "env env-#{Rails.env}"
    end
  end

  def build_group(group)
    label = t("active_admin.menu.#{group[:label]}")
    panel_id = "side-nav-#{group[:id]}"
    div class: group_classes(group), "data-group": group[:id], "data-nav-label": label do
      button type: "button", class: "nav-group__toggle", "aria-controls": panel_id, "aria-expanded": "false" do
        text_node icon(group[:icon])
        span label, class: "nav-group__label"
        span t("active_admin.menu.rail.#{group[:id]}"), class: "nav-group__rail-label"
      end
      div id: panel_id, class: "nav-group__panel" do
        div class: "nav-group__header" do
          span label
          build_pin_button
        end
        ul do
          group[:items].each { |item| item[:items] ? build_subgroup(item) : li { build_link(item) } }
        end
      end
    end
  end

  def build_subgroup(group)
    label = t("active_admin.menu.#{group[:label]}")
    label_id = "side-nav-#{group[:id]}"
    li class: "nav-subgroup", "data-nav-label": label do
      span label, id: label_id, class: "nav-subgroup__label"
      ul "aria-labelledby": label_id do
        group[:items].each { |item| li { build_link(item) } }
      end
    end
  end

  def build_pin_button
    button type: "button", class: "nav-pin", title: pin_label(pinned?), "aria-label": pin_label(pinned?) do
      text_node icon(:pin)
    end
  end

  def build_link(item)
    path = helpers.public_send(item[:path])
    current = path == @current_path
    a t("active_admin.menu.#{item[:label]}"), href: path, class: ("is-current" if current), "aria-current": ("page" if current)
  end

  def build_user_menu
    user = @arbre_context.assigns[:current_user]
    details class: "user-nav" do
      summary title: user.email, "aria-label": user.email do
        span user.email.first.upcase, class: "avatar"
        span user.email, class: "user-nav__email"
      end
      div class: "user-menu" do
        text_node link_to(user.email, admin_user_path(user.id), class: "user-menu__email")
        div t("active_admin.menu.language.language"), class: "user-menu__label"
        %i[en fr es].each do |locale|
          current = I18n.locale == locale
          text_node link_to(t("locales.#{locale}"), admin_dashboard_change_language_path(locale: locale), method: :post,
            class: ("is-current" if current), "aria-current": ("true" if current))
        end
        if helpers.admin_design_switchable?
          text_node link_to(t("active_admin.admin_design.use_classic"), "#", class: "user-menu__design", "data-admin-design": "classic")
        end
        text_node link_to(icon(:logout) + t("active_admin.menu.logout"), destroy_user_session_path, class: "logout")
      end
    end
  end

  # Wide screens only; narrow ones keep it in the user menu alone
  def build_logout_link
    label = t("active_admin.menu.logout")
    text_node link_to(icon(:logout), destroy_user_session_path, class: "top-bar-logout", title: label, "aria-label": label)
  end

  def icon(name)
    %(<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">#{ICONS.fetch(name)}</svg>).html_safe # rubocop:disable Rails/OutputSafety -- only the static ICONS markup
  end

  def pinned?
    helpers.cookies[PINNED_COOKIE] == "1"
  end

  def pin_label(pinned)
    t(pinned ? "active_admin.menu.unpin" : "active_admin.menu.pin")
  end

  # is-shown: its panel is beside the rail; is-open: unfolded in the drawer (side_nav.js keeps the cookie)
  def group_classes(group)
    current = contains_current?(group)
    classes = ["nav-group"]
    classes << "has-current" if current
    classes << "is-shown" if group == pinned_group
    classes << "is-open" if current || open_groups.include?(group[:id])
    classes.join(" ")
  end

  # Pages outside the menu show the first group
  def pinned_group
    return unless pinned?

    @pinned_group ||= @menu.find { contains_current?(it) } || @menu.first
  end

  def open_groups
    helpers.cookies[OPEN_GROUPS_COOKIE].to_s.split(",")
  end

  def contains_current?(group)
    group[:items].any? { |item| item[:items] ? contains_current?(item) : helpers.public_send(item[:path]) == @current_path }
  end

  # The menu path the current page belongs to: the longest one the request path starts with
  def current_menu_path
    request_path = helpers.request.path
    return admin_dashboard_path if request_path == admin_root_path

    menu_paths(@menu).map { helpers.public_send(it) }
      .select { |path| request_path == path || request_path.start_with?("#{path}/") }
      .max_by(&:length)
  end

  def menu_paths(items)
    items.flat_map { |item| item[:items] ? menu_paths(item[:items]) : [item[:path]] }
  end

  def visible_items(items)
    items.filter_map do |item|
      if item[:items]
        children = visible_items(item[:items])
        item.merge(items: children) if children.any?
      elsif item_visible?(item[:subject])
        item
      end
    end
  end

  def item_visible?(subject)
    return true if subject.nil?
    return @arbre_context.assigns[:current_user].admin? if subject == :admin

    helpers.authorized?(:read, subject.constantize)
  end
end
