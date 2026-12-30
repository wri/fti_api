# frozen_string_literal: true

# Backoffice (admin panel, ActiveAdmin) authorization for admins and staff. The API uses Ability.
class BackofficeAbility
  include CanCan::Ability
  include Abilities::PermissionSets

  def initialize(user)
    return unless user&.backoffice_user?

    alias_action :version_history, :download_shapefile, :download_filtered_shapefiles, to: :read

    if user.admin?
      can :manage, :all
      cannot [:activate, :deactivate, :destroy], User, id: user.id
      return
    end

    can [:read, :change_language], ActiveAdmin::Page, name: "Dashboard"
    can [:read, :update], User, id: user.id
    permission_set_rules(user)

    can :download_protected, OperatorDocumentAnnex do |annex|
      annex.operator_document.present? && can?(:update, annex.operator_document)
    end
    can :download_protected, DocumentFile do |document_file|
      owner = document_file.owner
      owner = owner.operator_document if owner.is_a?(OperatorDocumentHistory)
      owner.present? && can?(:update, owner)
    end
  end
end
