# frozen_string_literal: true

ActiveAdmin.register Operator, as: "Producer" do
  extend BackRedirectable
  extend Versionable

  menu false

  config.sort_order = "created_at_desc"

  actions :all
  permit_params :holding_id, :name, :fa_id, :operator_type, :country_id, :is_active, :website,
    :logo, :delete_logo, :force_translations_from, fmu_ids: [], translations_attributes: [:id, :locale, :details]

  member_action :activate, method: :put do
    resource.update(is_active: true)
    redirect_back_or_to(admin_producers_path, notice: I18n.t("active_admin.operator_page.producer_activated"))
  end

  member_action :deactivate, method: :put do
    resource.update(is_active: false)
    redirect_back_or_to(admin_producers_path, notice: I18n.t("active_admin.operator_page.producer_deactivated"))
  end

  config.clear_action_items!

  action_item :toggle_active, only: [:show], if: -> { !resource.special_unknown? && authorized?(:activate, resource) } do
    if resource.is_active
      link_to I18n.t("shared.deactivate"), deactivate_admin_producer_path(resource),
        method: :put, data: {confirm: I18n.t("active_admin.operator_page.confirm_deactivate", name: resource.name)}
    else
      link_to I18n.t("shared.activate"), activate_admin_producer_path(resource),
        method: :put, data: {confirm: I18n.t("active_admin.operator_page.confirm_activate", name: resource.name)}
    end
  end

  action_item :edit, only: [:show], if: -> { !resource.special_unknown? && authorized?(:update, resource) } do
    link_to I18n.t("active_admin.operator_page.edit"), edit_admin_producer_path(resource)
  end

  action_item :delete, only: [:show], if: -> { resource.can_hard_delete? && authorized?(:destroy, resource) } do
    link_to I18n.t("active_admin.operator_page.delete"),
      admin_producer_path(resource),
      method: :delete,
      data: {confirm: I18n.t("active_admin.operator_page.confirm_delete")}
  end

  action_item :new, only: [:index], if: -> { authorized?(:new, Operator) } do
    link_to I18n.t("active_admin.operator_page.new"), new_admin_producer_path
  end

  member_action :force_translations do
    translate_from = params[:translate_from] || I18n.locale
    TranslationJob.perform_later(resource, translate_from)
    redirect_to admin_producer_path(resource), notice: I18n.t("active_admin.shared.translating_entity")
  end

  action_item :force_translations, only: :show, if: proc { authorized?(:force_translations, resource) } do
    dropdown_menu I18n.t("active_admin.shared.force_translations") do
      I18n.available_locales.sort.each do |locale|
        item I18n.t("locales.#{locale}"), force_translations_admin_producer_path(producer, translate_from: locale)
      end
    end
  end

  csv do
    column :id
    column :holding_id
    column :is_active
    column :country do |operator|
      operator.country.name
    rescue
      nil
    end
    column :fa_id
    column :name
    column :details
    column :score_absolute do |operator|
      ("%.2f" % operator.score_operator_observation&.score).to_s
    rescue
      nil
    end
    column :obs_per_visit do |operator|
      operator.score_operator_observation&.obs_per_visit
    end
    column I18n.t("active_admin.operator_page.docs_perc") do |operator|
      operator.score_operator_document&.all
    end
  end

  index do
    column :is_active
    column :id
    column :holding
    column :country, sortable: "country_translations.name"
    column :name, sortable: :name
    column :fmu do |operator|
      fmus = []
      operator.fmus.each do |fmu|
        fmus << (link_to fmu.name, admin_fmu_path(fmu))
      end
      safe_join(fmus, ", ")
    end
    column I18n.t("active_admin.operator_page.obs_visit"), :obs_per_visit, sortable: true do |operator|
      operator.score_operator_observation&.obs_per_visit
    end
    column I18n.t("active_admin.operator_page.docs_perc"), :percentage_valid_documents_all, sortable: true do |operator|
      (operator.score_operator_document.all * 100).to_i
    rescue
      nil
    end
    column(:created_at) { |o| o.created_at.to_date }
    column(I18n.t("active_admin.shared.actions")) do |operator|
      next if operator.special_unknown? || !authorized?(:activate, operator)

      if operator.is_active
        link_to I18n.t("shared.deactivate"), deactivate_admin_producer_path(operator),
          method: :put, data: {confirm: I18n.t("active_admin.operator_page.confirm_deactivate", name: operator.name)}
      else
        link_to I18n.t("shared.activate"), activate_admin_producer_path(operator),
          method: :put, data: {confirm: I18n.t("active_admin.operator_page.confirm_activate", name: operator.name)}
      end
    end

    actions defaults: false do |operator|
      item I18n.t("active_admin.view"), admin_producer_path(operator)
      item I18n.t("active_admin.edit"), edit_admin_producer_path(operator) unless operator.special_unknown?
      if operator.can_hard_delete?
        item I18n.t("active_admin.delete"), admin_producer_path(operator), method: :delete, data: {confirm: I18n.t("active_admin.operator_page.confirm_delete")}
      end
    end
  end

  scope -> { I18n.t("active_admin.all") }, :all, default: true
  scope -> { I18n.t("active_admin.shared.active") }, :active
  scope -> { I18n.t("active_admin.shared.inactive") }, :inactive

  filter :country,
    as: :select,
    collection: -> { limit_to_access_countries(Country.joins(:operators).by_name_asc.distinct) }
  filter :id,
    as: :select, label: -> { Operator.human_attribute_name(:name) },
    collection: -> { limit_to_access_countries(Operator.order(:name)).pluck(:name, :id) }
  filter :fa_id_present, as: :boolean, label: proc { I18n.t("active_admin.operator_page.with_fa_uuid") }
  filter :fmus_id_null, as: :boolean, label: proc { I18n.t("active_admin.operator_page.fmus_id_null") }

  dependent_filters do
    {
      country_id: {
        id: Operator.pluck(:country_id, :id)
      }
    }
  end

  sidebar :fmus, only: :show, if: proc { resource.fmus.any? } do
    ul do
      resource.fmus.collect do |fmu|
        li link_to(fmu.name, admin_fmu_path(fmu.id))
      end
    end
  end

  sidebar :observations, only: :show,
    if: proc { resource.all_observations.with_deleted.any? || resource.relevant_observations.with_deleted.any? } do
    get_observation_list = proc do |scope|
      parts = []
      observation_links = scope.order(:id).collect do |observation|
        link_to(observation.id, admin_observation_path(observation.id))
      end
      parts << safe_join(observation_links, ", ")
      parts << " "
      if scope.deleted.any?
        deleted_ids = scope.deleted.pluck(:id).join(", ")
        parts << "(#{I18n.t("active_admin.shared.deleted")}: #{deleted_ids})"
      end
      safe_join(parts)
    end

    div { get_observation_list.call resource.all_observations }
    if resource.relevant_observations.with_deleted.any?
      h6 I18n.t("active_admin.operator_page.marked_as_relevant"), class: "my-5px"
      div { get_observation_list.call resource.relevant_observations }
    end
  end

  sidebar :sawmills, only: :show, if: proc { authorized?(:read, Sawmill) && resource.sawmills.any? } do
    ul do
      resource.sawmills.collect do |sawmill|
        li link_to(sawmill.name, admin_sawmill_path(sawmill.id))
      end
    end
  end

  form do |f|
    edit = !f.object.new_record?
    f.semantic_errors(*f.object.errors.attribute_names)
    f.inputs I18n.t("active_admin.operator_page.operator_details") do
      f.input :name
      f.input :holding, as: :select
      f.input :fa_id, as: :string, label: I18n.t("active_admin.operator_page.with_fa_uuid")
      f.input :operator_type, as: :select, collection: Operator.translated_types
      f.input :country, collection: access_country_options(Country.by_name_asc, f.object.country), input_html: {disabled: edit}

      if f.object.logo.present?
        f.input :logo, as: :file, hint: image_tag(f.object.logo.url(:thumbnail))
        f.input :delete_logo, as: :boolean, required: false, label: I18n.t("active_admin.operator_page.remove_logo")
      else
        f.input :logo, as: :file
      end
      f.input :website
      available_fmus = limit_to_access_countries(Fmu.filter_by_free)
      if edit
        available_fmus = []
        limit_to_access_countries(Fmu.filter_by_free).find_each { |x| available_fmus << x }
        f.object.fmus.find_each { |x| available_fmus << x }
        f.input :fmus, collection: available_fmus, input_html: {disabled: true}
      else
        f.input :fmus, collection: available_fmus
      end
      f.input :is_active
      f.input :force_translations_from, label: I18n.t("active_admin.shared.translate_from"),
        as: :select,
        collection: I18n.available_locales.sort,
        include_blank: true,
        hint: I18n.t("active_admin.shared.translate_from_hint"),
        input_html: {class: "translate_from"}
      f.translated_inputs "Translations", switch_locale: false do |t|
        t.input :details, as: :text
        t.input :details_translated_from, input_html: {disabled: true}
      end
    end
    f.actions
  end

  show do
    # same format as on the portal: 97.22%, 100%
    percentage = ->(value) { "#{format("%.2f", value * 100).delete_suffix(".00")}%" if value }

    attributes_table do
      row :id
      row :is_active
      row :holding
      row :name
      row :slug
      row(:operator_type) { |o| Operator.translated_type(o.operator_type) }
      row :fa_id
      translated_row :details
      row :country
      row :logo do |o|
        link_to o.logo&.identifier, o.logo&.url if o.logo&.url
      end
      row :address
      row :website
      row :fmus
      row :percentage_valid_documents_all do |operator|
        percentage.call(operator.score_operator_document&.all)
      end
      row :obs_per_visit do |operator|
        operator.score_operator_observation&.obs_per_visit
      end
      row :score_absolute do |operator|
        operator.score_operator_observation&.score
      end
      row :created_at
      row :updated_at
    end

    # What needs action first, what the producer never sent last
    status_order = %w[doc_pending doc_invalid doc_expired doc_valid doc_not_required doc_not_provided]
    documents = resource.operator_documents.includes(:required_operator_document, :fmu).sort_by do |od|
      [status_order.index(od.status), od.required_operator_document.name, od.fmu&.name.to_s]
    end
    if documents.any?
      documents_panel = panel I18n.t("active_admin.operator_page.documents"), id: "producer_documents" do
        table_for documents do
          column(OperatorDocument.model_name.human) { |od| link_to od.required_operator_document.name, admin_operator_document_path(od) }
          column(OperatorDocument.human_attribute_name(:fmu)) { |od| link_to od.fmu.name, admin_fmu_path(od.fmu) if od.fmu }
          tag_column OperatorDocument.human_attribute_name(:status), :status, &:detailed_status
          column OperatorDocument.human_attribute_name(:expire_date), :expire_date
        end
      end
      documents_panel.header_action link_to(I18n.t("active_admin.operator_page.view_all_documents"),
        admin_operator_documents_path(q: {operator_id_eq: resource.id}))
    end

    if resource.fa_id.present?
      panel I18n.t("active_admin.operator_page.scores"), id: "producer_scores" do
        grouped_sod = ScoreOperatorDocument.where(operator_id: resource.id).group(:date).order(:date)
        attributes_table_for resource do
          row :total_documents do
            render partial: "score_evolution", locals: {
              scores: grouped_sod.maximum("total")
            }
          end
          row :percentage_by_type do
            render partial: "score_evolution", locals: {
              scores: [
                {name: "all", data: grouped_sod.maximum("all")},
                {name: "per_country", data: grouped_sod.maximum("country")},
                {name: "per_fmus", data: grouped_sod.maximum("fmu")}
              ]
            }
          end
        end
      end

      panel I18n.t("active_admin.operator_page.score_history_table"), id: "producer_score_history" do
        history = ScoreOperatorDocument.where(operator_id: resource.id).order(date: :desc)
        total = history.count
        visible = (params[:scores] == "all") ? total : 10
        scores = history.limit(visible + 1).to_a # one more to compare the last visible one with
        previous_scores = scores.each_cons(2).to_h { |score, previous| [score.id, previous] }

        table_for ScoreOperatorDocumentDecorator.decorate_collection(scores.first(visible), self) do
          column ScoreOperatorDocument.human_attribute_name(:date), :date
          column(ScoreOperatorDocument.human_attribute_name(:all)) { |score| percentage.call(score.all) }
          column(ScoreOperatorDocument.human_attribute_name(:fmu)) { |score| percentage.call(score.fmu) }
          column(ScoreOperatorDocument.human_attribute_name(:country)) { |score| percentage.call(score.country) }
          column ScoreOperatorDocument.human_attribute_name(:total), :total
          column(ScoreOperatorDocument.human_attribute_name(:public_summary_diff)) { |score| score.public_summary_diff(previous_scores[score.id]) }
          column(ScoreOperatorDocument.human_attribute_name(:private_summary_diff)) { |score| score.private_summary_diff(previous_scores[score.id]) }
          column I18n.t("active_admin.operator_page.documents"), &:document_history_link
        end
        if total > visible
          text_node link_to(I18n.t("active_admin.operator_page.show_all_scores", count: total),
            admin_producer_path(resource, scores: "all", anchor: "producer_score_history"))
        end
      end
    end
  end

  controller do
    def find_resource
      scoped_collection.unscope(:joins).where(id: params[:id]).first!
    end

    def scoped_collection
      end_of_association_chain
        .includes(
          :score_operator_document,
          :score_operator_observation,
          :holding,
          :fmus,
          country: :translations
        )
    end
  end
end
