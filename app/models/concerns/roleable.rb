# frozen_string_literal: true

module Roleable
  extend ActiveSupport::Concern

  included do
    has_one :user_permission, dependent: :destroy

    after_create :set_permissions, unless: :user_permission

    scope :filter_ngos, -> { joins(:user_permission).where(user_permissions: {user_role: "ngo"}) }
    scope :filter_operators, -> { joins(:user_permission).where(user_permissions: {user_role: "operator"}) }
    scope :filter_users, -> { joins(:user_permission).where(user_permissions: {user_role: "user"}) }
    scope :with_permission_set, ->(set) { joins(:user_permission).where(user_permissions: {user_role: "staff"}).where("? = ANY(user_permissions.permission_sets)", set.to_s) }
    scope :qc_candidates, -> { joins(:user_permission).where(user_permissions: {user_role: %w[admin ngo_manager]}).or(with_permission_set(:observations_qa)) }
    scope :document_notification_candidates, -> { joins(:user_permission).where(user_permissions: {user_role: "admin"}).or(with_permission_set(:private_sector)) }

    def admin?
      user_permission.user_role.in?("admin")
    end

    def staff?
      user_permission.user_role.in?("staff")
    end

    def backoffice_user?
      is_active? && (admin? || staff?)
    end

    def holding?
      user_permission.user_role.in?("holding")
    end

    def ngo?
      user_permission.user_role.in?("ngo")
    end

    def ngo_manager?
      user_permission.user_role.in?("ngo_manager")
    end

    def operator?
      user_permission.user_role.in?("operator")
    end

    def user?
      user_permission.user_role.in?("user")
    end

    def observation_tool_user?
      ngo? || ngo_manager?
    end

    def is_active_admin?
      admin? && is_active?
    end

    def is_active_ngo?
      ngo? && is_active?
    end

    def is_active_operator?
      operator? && is_active?
    end

    def is_active_user?
      user? && is_active?
    end

    def role_name
      case user_permission.user_role
      when "admin" then "Admin"
      when "ngo" then "NGO"
      when "operator" then "Operator"
      else
        "User"
      end
    end

    private

    def set_permissions
      create_user_permission(user_role: :user)
    end
  end

  class_methods do
  end
end
