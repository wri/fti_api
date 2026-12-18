# frozen_string_literal: true

ActiveAdmin.register Sawmill do
  extend BackRedirectable

  menu false

  config.order_clause

  actions :all
  permit_params :operator_id, :name, :lat, :lng, :is_active

  member_action :activate, method: :put do
    resource.update(is_active: true)
    redirect_to collection_path, notice: I18n.t("active_admin.shared.operator_activated")
  end

  index do
    column :is_active
    column :name
    column :operator, sortable: :name
    column :lat
    column :lng
    column(I18n.t("active_admin.shared.actions")) do |sawmill|
      unless sawmill.is_active
        a I18n.t("shared.activate"), href: activate_admin_sawmill_path(sawmill),
          "data-method": :put, "data-confirm": I18n.t("active_admin.sawmills_page.confirm_activate", name: sawmill.name)
      end
    end

    actions
  end

  scope -> { I18n.t("active_admin.all") }, :all, default: true
  scope -> { I18n.t("active_admin.shared.active") }, :active
  scope -> { I18n.t("active_admin.shared.inactive") }, :inactive

  filter :operator, label: proc { I18n.t("filters.operator") }, as: :select,
    collection: -> { limit_to_access_countries(Operator.joins(:sawmills).order(name: :asc)) }
  filter :name

  form do |f|
    edit = !f.object.new_record?
    f.semantic_errors(*f.object.errors.attribute_names)
    f.inputs I18n.t("active_admin.details", model: f.object.class.model_name.human) do
      f.input :operator, collection: access_country_options(Operator.order(:name), f.object.operator), input_html: {disabled: edit}
      f.input :name
      f.input :lat
      f.input :lng
      f.input :is_active
    end
    f.actions
  end

  csv do
    column "operator" do |s|
      s.operator&.name
    end
    column :name
    column :lat
    column :lng
    column :is_active
    column :created_at
    column :updated_at
  end

  show do
    attributes_table do
      row :operator
      row :name
      row :lat
      row :lng
      row :is_active
      row :created_at
      row :updated_at
    end
  end

  controller do
    def scoped_collection
      end_of_association_chain.includes(:operator)
    end
  end
end
