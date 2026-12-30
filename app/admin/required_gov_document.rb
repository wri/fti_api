# frozen_string_literal: true

ActiveAdmin.register RequiredGovDocument do
  extend BackRedirectable
  extend Versionable

  menu false

  active_admin_paranoia

  actions :all
  permit_params :required_gov_document_group_id, :document_type, :country_id, :position,
    :valid_period, translations_attributes: [:id, :name, :locale, :explanation]

  filter :required_gov_document_group, collection: -> {
    RequiredGovDocumentGroup
      .left_joins(:parent)
      .order(Arel.sql("coalesce(parents_required_gov_document_groups.position, required_gov_document_groups.position)"))
  }
  filter :country, collection: -> { Country.joins(:required_gov_documents).by_name_asc.distinct }
  filter :document_type, as: :select, collection: -> { RequiredGovDocument.human_enum_options(:document_type, database_values: true) }
  filter :translations_name_eq,
    as: :select,
    label: -> { RequiredGovDocument.human_attribute_name(:name) },
    collection: -> {
      RequiredGovDocument.with_translations(I18n.locale).order("required_gov_document_translations.name").pluck(:name)
    }
  filter :updated_at

  controller do
    def scoped_collection
      end_of_association_chain.with_translations(I18n.locale)
        .includes(country: :translations, required_gov_document_group: [:translations, parent: :translations])
    end
  end

  csv do
    column "required_gov_document_group" do |rd|
      rd.required_gov_document_group&.name
    end
    column "country" do |rd|
      rd.country&.name
    end
    column :name
  end

  index do
    column :required_gov_document_group
    column :country
    column :position
    column :name, sortable: "required_gov_document_translations.name"
    column :document_type

    actions
  end

  form do |f|
    f.semantic_errors(*f.object.errors.attribute_names)
    f.inputs I18n.t("active_admin.details", model: f.object.class.model_name.human) do
      editing = !object.new_record?
      f.input :required_gov_document_group, collection: RequiredGovDocumentGroup
        .left_joins(:parent)
        .order(Arel.sql("coalesce(parents_required_gov_document_groups.position, required_gov_document_groups.position)"))
      f.input :country, input_html: {disabled: editing}
      f.input :position
      f.input :document_type, as: :select, collection: RequiredGovDocument.human_enum_options(:document_type),
        include_blank: false, input_html: {disabled: editing}
      f.input :valid_period
      f.inputs I18n.t("active_admin.shared.translated_fields") do
        f.translated_inputs "Translations", switch_locale: false do |t|
          t.input :name
          t.input :explanation
        end
      end
    end
    f.actions
  end
end
