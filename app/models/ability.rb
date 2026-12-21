# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user = nil)
    alias_action :create, :read, :update, :destroy, to: :crud
    alias_action :read, :update, :destroy, to: :rud
    alias_action :create, :read, :update, to: :cru
    alias_action :read, :update, to: :ru
    alias_action :destroy, :update, to: :ud

    if user
      if user.activated?
        user.user_permission.permissions.each do |entity, actions|
          actions.each do |action, conditions|
            # jsonb keys are strings; cancancan needs symbols to join associations
            can action.to_sym, (klass = entity.classify.safe_constantize) ? klass : entity.to_sym, conditions.deep_symbolize_keys
          end
        end

        cannot [:activate, :deactivate, :destroy], User, id: user.id
        cannot [:edit, :update], UserPermission, user_id: user.id

        if user.user_permission.user_role == "bo_manager"
          can [:read, :change_language], ActiveAdmin::Page, name: "Dashboard"
          can :read, ActiveAdmin::Comment
          can :create, ActiveAdmin::Comment
          can :manage, ActiveAdmin::Comment, author_id: user.id
        end
        can :ru, Notification, user_id: user.id
        can :dismiss, Notification, user_id: user.id
        can :download_protected, OperatorDocumentAnnex do |annex|
          can? :update, annex.operator_document
        end
        can :download_protected, DocumentFile do |document_file|
          if document_file.owner.is_a?(OperatorDocumentHistory)
            can? :manage, document_file.owner.operator_document
          else
            can? :manage, document_file.owner
          end
        end
        can :download_protected, GovDocument do |gov_document|
          GovDocument.country_pages_enabled? && can?(:update, gov_document)
        end
      else
        can [:read], User, id: user.id
      end
    end
    can :read, [Country, Fmu, Category, Subcategory, Law, Species,
      OperatorDocument, OperatorDocumentHistory, RequiredOperatorDocument,
      RequiredOperatorDocumentGroup, ObservationReport, ObservationDocument,
      Partner, OperatorDocumentAnnex, Sawmill, Faq, Tutorial, HowTo, Tool, Newsletter,
      CountryLink, CountryVpa, RequiredGovDocumentGroup, RequiredGovDocument,
      GovDocument, ScoreOperatorDocument, AboutPageEntry, Page, PageSection]
    can :read, Observation, is_active: true
    can :read, Observer, is_active: true
    can :read, Operator, is_active: true
    can :create, Operator, is_active: false
  end
end
