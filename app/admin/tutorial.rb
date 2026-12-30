# frozen_string_literal: true

ActiveAdmin.register Tutorial do
  extend BackRedirectable

  menu false

  config.order_clause

  permit_params :position, translations_attributes: [:id, :locale, :name, :description, :_destroy]

  filter :position, as: :select
  filter :name

  index do
    column :position
    column :name
    column :description

    actions
  end

  form do |f|
    f.semantic_errors(*f.object.errors.attribute_names)
    f.inputs I18n.t("active_admin.details", model: f.object.class.model_name.human) do
      f.input :position
      f.translated_inputs "Translations", switch_locale: false do |t|
        t.input :name
        t.input :description, as: :html_editor
      end
    end
    f.actions
  end

  show do
    attributes_table do
      row :position
      row :name
      row :description
    end
  end
end
