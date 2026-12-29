# frozen_string_literal: true

ActiveAdmin.register_page "Dashboard" do
  menu false

  page_action :change_language, method: :post do
    if current_user.update(locale: params[:locale])
      redirect_back_or_to(admin_dashboard_path, notice: t("active_admin.dashboard_page.change_language.language_changed"))
    else
      redirect_back_or_to(admin_dashboard_path, notice: t("active_admin.dashboard_page.change_language.language_unchanged"))
    end
  end

  page_action :deploy_portal, method: :post do
    authorize! :deploy_portal
    if system "rake deploy:portal"
      redirect_to admin_dashboard_path, notice: t("active_admin.dashboard_page.deploy_portal.deployed")
    else
      redirect_to admin_dashboard_path, alert: t("active_admin.dashboard_page.deploy_portal.error")
    end
  end

  page_action :deploy_ot, method: :post do
    authorize! :deploy_ot
    if system "rake deploy:tools"
      redirect_to admin_dashboard_path, notice: t("active_admin.dashboard_page.deploy_ot.deployed")
    else
      redirect_to admin_dashboard_path, alert: t("active_admin.dashboard_page.deploy_ot.error")
    end
  end

  content title: proc { I18n.t("active_admin.dashboard") } do
    scope = ->(relation) { active_admin_authorization.scope_collection(relation) }
    render "admin/dashboard/overview", dashboard: AdminDashboard.new(scope)
  end
end
