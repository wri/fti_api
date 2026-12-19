# frozen_string_literal: true

class Admin::GlobalSearchController < ApplicationController
  before_action :authenticate_user!
  before_action :set_admin_locale
  skip_before_action :restore_search_filters
  skip_after_action :save_search_filters

  def index
    @groups = AdminGlobalSearch.new(params[:q], ability: current_ability).groups
    render layout: false
  end

  private

  # the admin panel's ability, not CanCan's default Ability
  def current_ability
    @current_ability ||= ActiveAdmin.application.namespaces[:admin].cancan_ability_class.constantize.new(current_user)
  end
end
