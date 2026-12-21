# frozen_string_literal: true

module ActiveAdmin
  # Index filters: the main ones in a row above the table, the rest in a "More filters" drawer of the same form
  # (filters_bar.js). Mark the main ones with `filter :name, primary: true`, else the first ones are main.
  # The classic design (AdminDesignHelper) keeps ActiveAdmin's filters sidebar.
  module FiltersBarExtension
    DEFAULT_PRIMARY_COUNT = 3

    def active_admin_filters_form_for(search, filters, options = {})
      return super(search, filters.transform_values { |opts| opts.except(:primary) }, options) if admin_design_classic?

      options = {builder: ActiveAdmin::Filters::FormBuilder, url: collection_path, html: {class: "filter_form"}}
        .deep_merge(options)
        .deep_merge(html: {method: :get, "aria-label": I18n.t("active_admin.sidebars.filters")}, as: :q)
      primary, more = split_filters(filters.select { |_attribute, opts| filter_shown?(opts) })

      form_for search, options do |f|
        primary.each { |attribute, opts| build_filter(f, attribute, opts) }
        concat filter_buttons(f, more_filters: more.any?)
        concat more_filters_drawer(f, more) if more.any?
      end
    end

    private

    def filter_shown?(opts)
      return false if opts.key?(:if) && !call_method_or_proc_on(self, opts[:if])
      return false if opts.key?(:unless) && call_method_or_proc_on(self, opts[:unless])

      true
    end

    def split_filters(filters)
      return filters.partition { |_attribute, opts| opts[:primary] } if filters.any? { |_attribute, opts| opts[:primary] }
      return [filters.to_a, []] if filters.size <= DEFAULT_PRIMARY_COUNT + 1

      [filters.first(DEFAULT_PRIMARY_COUNT), filters.drop(DEFAULT_PRIMARY_COUNT)]
    end

    def build_filter(form, attribute, opts)
      opts = opts.except(:if, :unless, :primary)
      opts[:input_html] = instance_exec(&opts[:input_html]) if opts[:input_html].is_a?(Proc)
      form.filter attribute, opts
    end

    def filter_buttons(form, more_filters:)
      content_tag :div, class: "buttons" do
        safe_join [
          (more_filters_button if more_filters),
          submit_and_clear(form),
          hidden_field_tags_for(params, except: except_hidden_fields)
        ].compact
      end
    end

    def submit_and_clear(form)
      form.submit(I18n.t("active_admin.filters.buttons.filter")) +
        link_to(I18n.t("active_admin.filters.buttons.clear"), "#", class: "clear_filters_btn")
    end

    def more_filters_button
      button_tag type: "button", class: "filters-more-btn", "aria-controls": "filters_drawer", "aria-expanded": "false" do
        filters_icon("M2 4h12M4.5 8h7M7 12h2", size: 14) + I18n.t("active_admin.filters.more_filters")
      end
    end

    def filters_icon(path, size:)
      content_tag :svg, content_tag(:path, nil, d: path, fill: "none", stroke: "currentColor", "stroke-width": "1.6", "stroke-linecap": "round"),
        viewBox: "0 0 16 16", width: size, height: size, "aria-hidden": "true"
    end

    def more_filters_drawer(form, filters)
      header = content_tag(:div, class: "filters-drawer__header") do
        content_tag(:h3, I18n.t("active_admin.filters.more_filters"), id: "filters_drawer_title") +
          button_tag(filters_icon("M4 4l8 8M12 4l-8 8", size: 16), type: "button", class: "filters-drawer__close",
            "aria-label": I18n.t("active_admin.shared.close"))
      end
      body = content_tag(:div, class: "filters-drawer__body") do
        filters.each { |attribute, opts| build_filter(form, attribute, opts) }
      end
      footer = content_tag(:div, submit_and_clear(form), class: "filters-drawer__footer")

      content_tag(:div, nil, class: "filters-drawer__backdrop") +
        content_tag(:div, header + body + footer, id: "filters_drawer", class: "filters-drawer", role: "dialog",
          tabindex: "-1", "aria-modal": "true", "aria-labelledby": "filters_drawer_title",
          "data-remove-label": I18n.t("active_admin.filters.remove_filter"))
    end
  end
end
