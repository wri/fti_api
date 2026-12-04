# frozen_string_literal: true

ActiveAdmin.register_page "Access Control" do
  # menu parent: 'User Management', priority: 2
  menu false

  page_action :edit do
  end

  controller do
    def index
      @page_title = I18n.t("active_admin.menu.user_management.access_control")
      render layout: "active_admin"
    end

    def edit
      @up = User.find(params["format"]).user_permission
      @page_title = I18n.t("active_admin.menu.user_management.access_control")
      render layout: "active_admin"
    end
  end
end
