# frozen_string_literal: true

module Abilities
  # Backoffice rules for staff, one method per UserPermission::PERMISSION_SETS entry.
  # Only hash conditions: ActiveAdmin scopes index pages with accessible_by.
  # Country-scoped sets use the staff member's access countries (user_permissions.access_country_ids).
  module PermissionSets
    QC_IN_PROGRESS = ["QC1 in progress", "QC2 in progress"].freeze

    CONTENT_MODELS = [
      Page, PageSection, Faq, Tutorial, HowTo, Newsletter, Partner, Donor,
      AboutPageEntry, CountryLink, CountryVpa, Tool, UploadedDocument
    ].freeze

    private

    def permission_set_rules(user)
      user.user_permission.permission_sets.each do |set|
        send(:"#{set}_rules", user)
      end
    end

    def observations_qa_rules(user)
      country_ids = user.user_permission.access_country_ids

      can [:read, :update, :reject, :force_translations], Observation, country_id: country_ids
      can :start_qc, Observation, country_id: country_ids, observers: {id: user.reviewable_observer_ids}
      can [:read, :update], ObservationReport, observations: {country_id: country_ids}
      can [:read, :update], ObservationDocument, observation_report: {observations: {country_id: country_ids}}
      can :read, Observer, countries: {id: country_ids}
      can :create, QualityControl,
        reviewer_id: user.id,
        reviewable_type: "Observation",
        reviewable_id: user.quality_controlable_observations.where(country_id: country_ids, validation_status: QC_IN_PROGRESS).distinct.pluck(:id)
    end

    def private_sector_rules(user)
      country_ids = user.user_permission.access_country_ids

      can [:read, :update, :approve, :reject, :perform_qc, :batch_action], OperatorDocument, operator: {country_id: country_ids}
      can :read, OperatorDocumentHistory, operator: {country_id: country_ids}
      can [:read, :update, :approve, :reject], OperatorDocumentAnnex, operator_document: {operator: {country_id: country_ids}}

      # new forms start without a country; create re-checks the submitted record
      can :new, [Operator, Fmu, FmuOperator, Sawmill, RequiredOperatorDocument, ProtectedArea]
      can [:read, :create, :update, :activate, :deactivate, :force_translations], Operator, country_id: country_ids
      can [:read, :create, :update, :batch_action], Fmu, country_id: country_ids
      can [:read, :create, :update], FmuOperator, fmu: {country_id: country_ids}
      can [:read, :create, :update, :activate], Sawmill, operator: {country_id: country_ids}
      can [:read, :create, :update], [RequiredOperatorDocument, ProtectedArea], country_id: country_ids
      can :read, [RequiredOperatorDocumentGroup, Holding]
    end

    def content_rules(_user)
      can :manage, CONTENT_MODELS
    end
  end
end
