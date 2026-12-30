# frozen_string_literal: true

ActiveAdmin.register Page do
  extend BackRedirectable

  menu false

  permit_params :slug, available_in_languages: [], translations_attributes: [:id, :locale, :title, :body, :_destroy]

  filter :slug

  controller do
    def scoped_collection
      end_of_association_chain.with_translations(I18n.locale)
    end
  end

  csv do
    column :title
    column :slug
    column :created_at
    column :updated_at
  end

  index do
    column :title
    column :slug
    column :created_at
    column :updated_at

    actions
  end

  form do |f|
    f.semantic_errors(*f.object.errors.attribute_names)
    f.inputs do
      f.input :slug, input_html: {disabled: f.object.protected?}, hint: f.object.protected? ? I18n.t("active_admin.cms.protected_slug_hint") : nil
      f.input :available_in_languages, collection: I18n.available_locales, multiple: true, hint: I18n.t("active_admin.cms.available_in_languages_hint")
    end
    f.translated_inputs "Translations", switch_locale: false, available_locales: f.object.available_in_languages&.map(&:to_sym) || I18n.available_locales do |t|
      t.input :title
      t.input :body, as: :html_editor, input_html: {class: "ql-editor-big"}
    end
    f.actions
  end

  show do
    attributes_table do
      translated_row :title, locales: resource.available_in_languages
      row :slug
      row :available_in_languages
      translated_row(:body, locales: resource.available_in_languages) { |entry| sanitize(entry.body) }
      row :created_at
      row :updated_at
    end

    panel PageSection.model_name.human(count: 2) do
      table_for resource.sections.includes(:translations) do
        column :position
        column :title
        column :code
        column("") do |section|
          safe_join([
            link_to(I18n.t("active_admin.edit"), edit_admin_page_page_section_path(resource, section)),
            link_to(I18n.t("active_admin.delete"), admin_page_page_section_path(resource, section), method: :delete, data: {confirm: I18n.t("active_admin.delete_confirmation")})
          ], " ")
        end
      end
      div link_to(I18n.t("active_admin.new_model", model: PageSection.model_name.human), new_admin_page_page_section_path(resource))
    end
  end
end
