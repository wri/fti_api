# frozen_string_literal: true

ActiveAdmin.register ObservationReport do
  extend BackRedirectable
  extend Versionable

  menu false

  actions :all, except: [:new]

  permit_params :user_id, :title, :mission_type, :publication_date, :attachment, observer_ids: []

  config.order_clause
  active_admin_paranoia

  controller do
    def scoped_collection
      end_of_association_chain.includes([:observers, [observations: :translations], [observations: [country: :translations]]])
    end

    def apply_filtering(chain)
      super.distinct
    end
  end

  member_action :really_destroy, method: :delete do
    if resource.deleted?
      resource.really_destroy!
      redirect_back_or_to(admin_observation_report_path, notice: I18n.t("active_admin.shared.report_removed"))
    else
      redirect_back_or_to(admin_observation_report_path, notice: I18n.t("active_admin.shared.recycle_report"))
    end
  end

  filter :observations_country_id,
    as: :select,
    label: -> { I18n.t("activerecord.models.country.one") },
    collection: -> { limit_to_access_countries(Country.with_observations.by_name_asc) }
  filter :title, as: :select, collection: -> { limit_to_access_countries(ObservationReport.order(:title)).pluck(:title).uniq }
  filter :observers, as: :select, label: -> { Observation.human_attribute_name(:observers) }, collection: -> { limit_to_access_countries(Observer.by_name_asc) }
  filter :observations, as: :select, collection: -> { limit_to_access_countries(Observation.order(:id)).pluck(:id) }
  filter :mission_type, as: :select, collection: -> { ObservationReport.translated_mission_types }
  filter :publication_date

  dependent_filters do
    {
      observations_country_id: {
        title: ObservationReport.joins(observations: :country).distinct.pluck(:country_id, :title),
        observer_ids: Observer.joins(:countries).pluck(:country_id, :id)
      }
    }
  end

  config.clear_action_items!

  action_item :edit_report, only: [:show], if: -> { authorized?(:update, observation_report) } do
    link_to I18n.t("active_admin.shared.edit_report"), edit_admin_observation_report_path(observation_report)
  end

  action_item :delete_report, only: [:show], if: -> { !observation_report.deleted? && authorized?(:destroy, observation_report) } do
    link_to I18n.t("active_admin.shared.delete_report"), admin_observation_report_path(observation_report),
      method: :delete, data: {confirm: ObservationReportDecorator.new(observation_report).delete_confirmation_text}
  end

  csv do
    column :id
    column :title
    column :mission_type, &:translated_mission_type
    column :publication_date
    column :attachment
    column I18n.t("activerecord.models.user") do |obsr|
      obsr.user&.name
    end
    column I18n.t("activerecord.models.observation.other") do |obsr|
      obsr.observations.map(&:id).sort.join(", ")
    end
    column :country do |o|
      o.observations.first&.country&.name
    end
    column :observers do |o|
      o.observers.map(&:name).sort.join(", ")
    end
    column :created_at
    column :updated_at
  end

  index do
    column :id
    column :title do |report|
      if report.deleted?
        report.title
      else
        link_to(report.title, admin_observation_report_path(report.id))
      end
    end
    column :mission_type, &:translated_mission_type
    column :publication_date
    column :attachment do |o|
      link_to o.attachment&.identifier, o.attachment&.url
    end
    column :user
    column :country do |o|
      country = o.observations.first&.country
      link_to(country.name, admin_country_path(country.id)) if country
    end
    column :observations do |o|
      links = []
      o.observations.sort_by(&:id).each do |obs|
        links << link_to(obs.id, admin_observation_path(obs.id))
      end
      safe_join(links, ", ")
    end
    column :observers do |o|
      links = []
      o.observers.find_each do |observer|
        links << link_to(observer.name, admin_monitor_path(observer.id))
      end
      safe_join(links, ", ")
    end
    column :created_at
    column :updated_at

    actions defaults: false do |report|
      if report.deleted?
        item I18n.t("active_admin.shared.restore"), restore_admin_observation_report_path(report), method: :put
        item I18n.t("active_admin.shared.remove_completely"), really_destroy_admin_observation_report_path(report),
          method: :delete, data: {confirm: I18n.t("active_admin.shared.sure_want_to_remove")}
      else
        item I18n.t("active_admin.shared.view"), admin_observation_report_path(report)
        item I18n.t("active_admin.shared.edit"), edit_admin_observation_report_path(report)
        item I18n.t("active_admin.shared.delete"), admin_observation_report_path(report),
          method: :delete, data: {confirm: ObservationReportDecorator.new(report).delete_confirmation_text}
      end
    end
  end

  form do |f|
    f.semantic_errors(*f.object.errors.attribute_names)
    f.inputs I18n.t("active_admin.shared.report_details") do
      f.input :user, collection: current_user.admin? ? User.order(:name) : [f.object.user].compact
      f.input :title
      f.input :mission_type, as: :select, collection: ObservationReport.translated_mission_types
      f.input :publication_date, as: :date_time_picker, picker_options: {timepicker: false, format: "Y-m-d"}
      f.input :attachment, as: :file, hint: preview_file_tag(f.object.attachment), input_html: {accept: "application/pdf"}
      f.input :observers, collection: access_country_options(Observer.by_name_asc, f.object.observers)
    end

    f.actions
  end

  show do
    attributes_table do
      row :title
      row :mission_type, &:translated_mission_type
      row :publication_date
      row :observers
      row :observations
      row :observation_documents
      row :user
      row :created_at
      row :updated_at
      row :deleted_at
      row :attachment do |o|
        link_to o.attachment&.identifier, o.attachment&.url
      end
    end
  end
end
