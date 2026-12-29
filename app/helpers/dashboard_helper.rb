# frozen_string_literal: true

module DashboardHelper
  DASHBOARD_ICONS = {
    document: '<path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9z"/><path d="M14 3v6h6M8 13h8M8 17h6"/>',
    annex: '<path d="M21 11.5l-8.8 8.8a5.5 5.5 0 0 1-7.8-7.8l8.8-8.8a3.7 3.7 0 0 1 5.2 5.2l-8.8 8.8a1.8 1.8 0 0 1-2.6-2.6l8.1-8.1"/>',
    observation: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    expiring: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.5 2"/>'
  }.freeze

  def dashboard_t(key, **)
    t("active_admin.dashboard_page.#{key}", **)
  end

  def dashboard_icon(name)
    content_tag :svg, DASHBOARD_ICONS.fetch(name).html_safe, # rubocop:disable Rails/OutputSafety
      viewBox: "0 0 24 24", width: 18, height: 18, fill: "none", stroke: "currentColor",
      "stroke-width": 1.8, "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": true
  end

  # "3 days ago", or the date when it is older than a month
  def dashboard_time(time)
    text = time.after?(AdminDashboard::RECENT.ago) ? dashboard_t(:ago, time: time_ago_in_words(time)) : l(time.to_date, format: :long).strip
    time_tag time, text, title: l(time, format: :long)
  end

  def dashboard_panel(title, link: nil, css: nil, &block)
    content_tag :div, class: ["panel", "dashboard-panel", css] do
      heading = content_tag(:h3, safe_join([title, (link_to(dashboard_t(:see_all), link, class: "dashboard-panel__link") if link)].compact))
      heading + content_tag(:div, capture(&block), class: "panel_contents")
    end
  end

  def registration_country(record)
    record.is_a?(Observer) ? record.countries.map(&:name).join(", ") : record.country&.name
  end

  def registration_type(record)
    return record.model_name.human unless record.is_a?(User)

    role = record.user_permission&.user_role
    [User.model_name.human, (UserPermission.human_enum_name(:user_role, role) if role)].compact.join(" · ")
  end

  def activity_author(activity)
    activity.author.is_a?(User) ? activity.author.name : activity.author.presence || dashboard_t("activity.system")
  end
end
