# frozen_string_literal: true

ActiveAdmin.register AboutPageEntry do
  extend BackRedirectable

  menu false

  config.sort_order = "position_asc"

  permit_params :position, :code, translations_attributes: [:id, :locale, :title, :body, :_destroy]

  filter :position, as: :select

  controller do
    def scoped_collection
      end_of_association_chain.with_translations(I18n.locale)
    end
  end

  csv do
    column :position
    column :title
    column :code
    column :body
    column :created_at
    column :updated_at
  end

  index do
    column :position
    column :title
    column :code
    column(:body) { |entry| sanitize(entry.body) }
    column :created_at
    column :updated_at

    actions
  end

  form do |f|
    f.semantic_errors(*f.object.errors.attribute_names)
    f.inputs I18n.t("active_admin.details", model: f.object.class.model_name.human) do
      f.input :position, hint: I18n.t("active_admin.cms.position_hint")
      f.input :code, hint: I18n.t("active_admin.cms.about_code_hint")
    end
    f.translated_inputs "Translations", switch_locale: false do |t|
      t.input :title
      t.input :body, as: :html_editor
    end
    f.actions
  end

  show do
    attributes_table do
      row :position
      translated_row :title
      row :code
      translated_row(:body) { |entry| sanitize(entry.body) }
      row :created_at
      row :updated_at
    end
  end
end
