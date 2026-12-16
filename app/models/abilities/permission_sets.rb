# frozen_string_literal: true

module Abilities
  # Admin panel rules for staff, one method per UserPermission::PERMISSION_SETS entry.
  # Only hash conditions: ActiveAdmin scopes index pages with accessible_by.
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
      monitor_ids = user.reviewable_observer_ids

      can :read, [Observation, ObservationReport, ObservationDocument, Observer, ObservationStatistic, ObservationReportStatistic]
      can [:update, :start_qc, :reject, :force_translations], Observation, observers: {id: monitor_ids}
      can :update, ObservationReport, observers: {id: monitor_ids}
      can :update, ObservationDocument, observation_report: {observers: {id: monitor_ids}}
      can :create, QualityControl,
        reviewer_id: user.id,
        reviewable_type: "Observation",
        reviewable_id: user.quality_controlable_observations.where(validation_status: QC_IN_PROGRESS).distinct.pluck(:id)
    end

    def private_sector_rules(user)
      country_ids = user.responsible_for_country_ids

      can [:read, :update, :approve, :reject, :perform_qc, :batch_action], OperatorDocument, operator: {country_id: country_ids}
      can :read, OperatorDocumentHistory, operator: {country_id: country_ids}
      can [:read, :update, :approve, :reject], OperatorDocumentAnnex, operator_document: {operator: {country_id: country_ids}}
      can :read, OperatorDocumentStatistic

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
