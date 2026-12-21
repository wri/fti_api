# frozen_string_literal: true

ActiveAdmin.register User do
  extend BackRedirectable

  menu false
  permit_params do
    permitted = [:email, :password, :password_confirmation, :country_id,
      :name, :first_name, :last_name, :organization_account, :locale]
    next permitted unless current_user.admin?

    permitted += [:observer_id, :operator_id, :holding_id,
      {qc1_observer_ids: [], qc2_observer_ids: [],
       managed_observer_ids: [],
       document_notification_country_ids: []}]
    next permitted if params[:id].present? && params[:id].to_s == current_user.id.to_s

    permitted + [:is_active, {user_permission_attributes: [:id, :user_role, {permission_sets: []}, {access_country_ids: []}]}]
  end

  filter :country, primary: true, as: :select, collection: -> { Country.joins(:users).by_name_asc.distinct }
  filter :holding_id_or_operator_holding_id,
    label: User.human_attribute_name(:holding),
    as: :select,
    collection: -> { Holding.order(:name) }
  filter :operator, primary: true
  filter :observer
  filter :user_permission_user_role_eq,
    label: proc { I18n.t("shared.role") },
    as: :select,
    collection: -> { UserPermission.human_enum_options(:user_role, database_values: true) }
  filter :name_in, label: -> { User.human_attribute_name(:name) }, as: :select, collection: -> { User.includes(:user_permission, :operator, :observer, country: :translations).map(&:name).uniq.compact.sort_by(&:downcase) }
  filter :email, primary: true, as: :select
  filter :created_at

  scope -> { I18n.t("active_admin.all") }, :all, default: true
  scope -> { I18n.t("active_admin.shared.locked") }, :access_locked

  controller do
    def scoped_collection
      User.includes([country: :translations], :user_permission, :observer, :operator, :holding)
    end
  end

  controller do
    def update
      model = :user

      if params[model][:password].blank?
        %w[password password_confirmation].each { |p| params[model].delete(p) }
      end

      super
    end
  end

  csv do
    column :is_active
    column "role" do |user|
      user.user_permission&.user_role
    end
    column :name
    column :email
    column "observer" do |user|
      user.observer&.name
    end
    column "operator" do |user|
      user.operator&.name
    end
    column "holding" do |user|
      user.holding&.name
    end
    column :created_at
  end

  index do
    column(I18n.t("active_admin.users_page.activation")) do |user|
      if user.id != current_user.id
        if user.is_active
          a I18n.t("shared.deactivate"), href: deactivate_admin_user_path(user), "data-method": :put,
            "data-confirm": I18n.t("active_admin.users_page.confirm_deactivate", name: user.name)
        else
          a I18n.t("shared.activate"), href: activate_admin_user_path(user), "data-method": :put,
            "data-confirm": I18n.t("active_admin.users_page.confirm_activate", name: user.name)
        end
      end
    end
    column I18n.t("active_admin.shared.unlock") do |user|
      if user.access_locked?
        a I18n.t("active_admin.shared.unlock"), href: unlock_admin_user_path(user), "data-method": :put,
          "data-confirm": I18n.t("active_admin.shared.confirm_unlock", name: user.name)
      end
    end
    column :is_active
    column I18n.t("active_admin.shared.locked"), :locked_at do |user|
      status_tag user.access_locked?
    end
    column I18n.t("shared.role"), :user_permission do |user|
      user.user_permission&.user_role
    end
    column :country
    column :name
    column :email
    column :observer
    column :operator
    column :holding
    column :current_sign_in_at
    column :created_at

    actions
  end

  show do
    attributes_table do
      row :organization_account
      row :first_name if resource.first_name.present?
      row :last_name if resource.last_name.present?
      row :name
      row :email
      row I18n.t("shared.role") do |user|
        user.user_permission&.user_role
      end
      if resource.staff?
        row UserPermission.human_attribute_name(:permission_sets) do |user|
          user.user_permission.permission_sets.map { UserPermission.human_permission_set(it) }.join(", ")
        end
        row UserPermission.human_attribute_name(:access_country_ids) do |user|
          Country.where(id: user.user_permission.access_country_ids).by_name_asc.map(&:name).join(", ")
        end
      end
      row :holding if resource.holding?
      row :operator if resource.operator?
      row :document_notification_countries if resource.admin? || resource.staff?
      row :observer if resource.ngo? || resource.ngo_manager?
      # row :managed_observers if resource.ngo? || resource.ngo_manager? || resource.admin?
      row :qc1_observers if resource.admin? || resource.staff? || resource.ngo_manager?
      row :qc2_observers if resource.admin? || resource.staff? || resource.ngo_manager?
      row :is_active
      row I18n.t("active_admin.shared.locked") do |user|
        status_tag user.access_locked?
      end
      row :locked_at if resource.locked_at.present?
      row(:locale) { |u| I18n.t("locales.#{u.locale}", default: u.locale) if u.locale.present? }
      row :country
      row :web_url
      row :current_sign_in_at
      row :updated_at
      row :created_at
    end
  end

  form do |f|
    editor_is_admin = current_user.admin?
    can_change_access = editor_is_admin && f.object != current_user

    f.semantic_errors(*f.object.errors.attribute_names)
    f.inputs I18n.t("active_admin.users_page.sections.profile") do
      f.input :name, input_html: {disabled: true}
      f.input :first_name
      f.input :last_name
      f.input :organization_account
      f.input :email
      f.input :country, collection: Country.includes(:translations)
      f.input :locale, as: :select, collection: I18n.available_locales
      f.input :password
      f.input :password_confirmation
    end

    if editor_is_admin
      f.inputs I18n.t("active_admin.users_page.sections.access") do
        f.object.build_user_permission if f.object.user_permission.nil?
        f.semantic_fields_for :user_permission do |p|
          p.input :user_role, as: :select, collection: UserPermission.human_enum_options(:user_role), include_blank: false,
            input_html: {disabled: !can_change_access}
          p.input :permission_sets, as: :check_boxes,
            collection: UserPermission::PERMISSION_SETS.map { [UserPermission.human_permission_set(it), it] },
            hint: I18n.t("active_admin.users_page.permission_sets_hint"),
            disabled: can_change_access ? [] : UserPermission::PERMISSION_SETS
          p.input :access_country_ids, as: :select, multiple: true,
            collection: Country.active.by_name_asc.map { [it.name, it.id] },
            hint: I18n.t("active_admin.users_page.access_country_ids_hint"),
            input_html: {disabled: !can_change_access}
        end
        f.input :observer
        # TODO: remove if removing managed_observers
        # f.input :managed_observers
        f.input :operator
        f.input :holding
        f.input :qc1_observers,
          as: :select,
          hint: I18n.t("active_admin.users_page.qc_observers_hint"),
          collection: Observer.includes(:responsible_qc1).by_name_asc.map { |o| [o.responsible_qc1.present? ? "#{o.name} (QC: #{o.responsible_qc1.name})" : o.name, o.id] }
        f.input :qc2_observers,
          as: :select,
          hint: I18n.t("active_admin.users_page.qc_observers_hint"),
          collection: Observer.includes(:responsible_qc2).by_name_asc.map { |o| [o.responsible_qc2.present? ? "#{o.name} (QC: #{o.responsible_qc2.name})" : o.name, o.id] }
        f.input :is_active if can_change_access
      end

      f.inputs I18n.t("active_admin.users_page.sections.notifications"), id: "user-notifications" do
        f.input :document_notification_countries, collection: Country.active.by_name_asc,
          hint: I18n.t("active_admin.users_page.document_notification_countries_hint")
      end
    end
    f.actions
  end

  member_action :activate, method: :put do
    resource.update(is_active: true) unless resource.id == current_user.id
    redirect_to collection_path, notice: I18n.t("active_admin.shared.user_activated")
  end

  member_action :deactivate, method: :put do
    resource.update(is_active: false) unless resource.id == current_user.id
    redirect_to collection_path, notice: I18n.t("active_admin.shared.user_deactivated")
  end

  member_action :unlock, method: :put do
    resource.unlock_access! if resource.access_locked?
    redirect_to collection_path, notice: I18n.t("active_admin.shared.user_unlocked")
  end
end
