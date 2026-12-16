require "rails_helper"
require "cancan/matchers"

RSpec.describe BackofficeAbility do
  subject(:ability) { described_class.new(user) }

  let(:dashboard) { ActiveAdmin.application.namespaces[:admin].resources.find { |r| r.is_a?(ActiveAdmin::Page) && r.name == "Dashboard" } }

  describe "admin" do
    let(:user) { create(:admin) }

    it { is_expected.to be_able_to(:manage, :all) }
    it { is_expected.to be_able_to(:destroy, create(:operator)) }
    it { is_expected.not_to be_able_to(:deactivate, user) }
    it { is_expected.to be_able_to(:deactivate, create(:admin)) }
  end

  describe "users outside the backoffice" do
    let(:user) { create(:ngo_manager) }

    it { is_expected.not_to be_able_to(:read, dashboard) }
    it { is_expected.not_to be_able_to(:read, user) }
  end

  describe "inactive staff" do
    let(:user) { create(:staff, is_active: false, permission_sets: %w[content]) }

    it { is_expected.not_to be_able_to(:read, dashboard) }
    it { is_expected.not_to be_able_to(:read, Page) }
  end

  describe "staff without permission sets" do
    let(:user) { create(:staff) }

    it { is_expected.to be_able_to(:read, dashboard) }
    it { is_expected.to be_able_to(:change_language, dashboard) }
    it { is_expected.not_to be_able_to(:deploy_portal, dashboard) }
    it { is_expected.to be_able_to(:update, user) }
    it { is_expected.not_to be_able_to(:read, create(:admin)) }
    it { is_expected.not_to be_able_to(:create, User) }

    it "cannot read any backoffice data" do
      [Observation, ObservationReport, Observer, OperatorDocument, OperatorDocumentAnnex, Operator, Fmu, Page, Faq, Country, Category, Notification].each do |klass|
        expect(ability).not_to be_able_to(:read, klass), klass.name
      end
    end
  end

  describe "observations_qa" do
    let(:assigned_monitor) { create(:observer) }
    let(:other_monitor) { create(:observer) }
    let(:user) { create(:staff, permission_sets: %w[observations_qa], qc1_observers: [assigned_monitor]) }
    let!(:assigned_observation) { create(:observation, observation_report: create(:observation_report, observers: [assigned_monitor])) }
    let!(:other_observation) { create(:observation, observation_report: create(:observation_report, observers: [other_monitor])) }

    it "reads all observations, reports, evidence and monitors" do
      expect(ability).to be_able_to(:read, other_observation)
      expect(ability).to be_able_to(:read, other_observation.observation_report)
      expect(ability).to be_able_to(:read, other_monitor)
      expect(Observation.accessible_by(ability)).to include(assigned_observation, other_observation)
    end

    it "acts only on observations of assigned monitors" do
      %i[update start_qc reject force_translations].each do |action|
        expect(ability).to be_able_to(action, assigned_observation), action
        expect(ability).not_to be_able_to(action, other_observation), action
      end
      expect(Observation.accessible_by(ability, :update)).to contain_exactly(assigned_observation)
      expect(ability).to be_able_to(:update, assigned_observation.observation_report)
      expect(ability).not_to be_able_to(:update, other_observation.observation_report)
    end

    it "cannot delete, restore or hide observations" do
      %i[destroy really_destroy restore batch_action].each do |action|
        expect(ability).not_to be_able_to(action, assigned_observation), action
      end
      expect(ability).not_to be_able_to(:update, assigned_monitor)
    end

    it "creates quality controls only as reviewer of assigned observations in QC" do
      assigned_observation.update_columns(validation_status: "QC1 in progress")
      other_observation.update_columns(validation_status: "QC1 in progress")

      expect(ability).to be_able_to(:create, QualityControl.new(reviewable: assigned_observation, reviewer: user))
      expect(ability).not_to be_able_to(:create, QualityControl.new(reviewable: assigned_observation, reviewer: create(:admin)))
      expect(ability).not_to be_able_to(:create, QualityControl.new(reviewable: other_observation, reviewer: user))
    end

    it "does not get other areas" do
      expect(ability).not_to be_able_to(:read, OperatorDocument)
      expect(ability).not_to be_able_to(:read, Page)
    end
  end

  describe "private_sector documents" do
    let(:country) { create(:country) }
    let(:other_country) { create(:country) }
    let(:operator) { create(:operator, country: country) }
    let(:other_operator) { create(:operator, country: other_country) }
    let!(:document) { create(:operator_document, operator: operator, force_status: "doc_pending") }
    let!(:other_document) { create(:operator_document, operator: other_operator, force_status: "doc_pending") }
    let(:user) { create(:staff, permission_sets: %w[private_sector], responsible_for_countries: [country]) }

    it "reviews documents of responsible countries only" do
      %i[read update approve reject perform_qc batch_action].each do |action|
        expect(ability).to be_able_to(action, document), action
        expect(ability).not_to be_able_to(action, other_document), action
      end
      expect(OperatorDocument.accessible_by(ability)).to contain_exactly(document)
      expect(ability).not_to be_able_to(:destroy, document)
      expect(ability).not_to be_able_to(:restore, document)
    end

    it "scopes document history" do
      expect(OperatorDocumentHistory.accessible_by(ability).pluck(:operator_id).uniq).to eq([operator.id])
    end

    it "scopes annexes through their document" do
      annex = create(:operator_document_annex, annex_documents: [AnnexDocument.new(documentable: document)]).reload
      other_annex = create(:operator_document_annex, annex_documents: [AnnexDocument.new(documentable: other_document)]).reload

      expect(ability).to be_able_to(:approve, annex)
      expect(ability).not_to be_able_to(:approve, other_annex)
      expect(OperatorDocumentAnnex.accessible_by(ability)).to contain_exactly(annex)
    end

    it "downloads protected files of documents it can review" do
      expect(ability).to be_able_to(:download_protected, document.document_file)
      expect(ability).not_to be_able_to(:download_protected, other_document.document_file)
      expect(Ability.new(user)).to be_able_to(:download_protected, document.document_file)
      expect(Ability.new(user)).not_to be_able_to(:download_protected, other_document.document_file)
    end
  end

  describe "private_sector producers" do
    let(:country) { create(:country) }
    let(:other_country) { create(:country) }
    let(:operator) { create(:operator, country: country) }
    let(:other_operator) { create(:operator, country: other_country) }
    let(:fmu) { create(:fmu, country: country) }
    let(:other_fmu) { create(:fmu, country: other_country) }
    let(:user) { create(:staff, permission_sets: %w[private_sector], responsible_for_countries: [country]) }

    it "manages producers of responsible countries without deleting them" do
      %i[read update activate deactivate].each do |action|
        expect(ability).to be_able_to(action, operator), action
        expect(ability).not_to be_able_to(action, other_operator), action
      end
      expect(ability).not_to be_able_to(:destroy, operator)
      expect(Operator.accessible_by(ability)).to include(operator)
      expect(Operator.accessible_by(ability)).not_to include(other_operator)
    end

    it "opens new forms but creates only in responsible countries" do
      expect(ability).to be_able_to(:new, Operator.new)
      expect(ability).to be_able_to(:create, Operator.new(country: country))
      expect(ability).not_to be_able_to(:create, Operator.new(country: other_country))
      expect(ability).not_to be_able_to(:create, Sawmill.new(operator: other_operator))
    end

    it "manages FMUs, allocations and sawmills of responsible countries" do
      expect(ability).to be_able_to(:update, fmu)
      expect(ability).not_to be_able_to(:update, other_fmu)
      expect(ability).not_to be_able_to(:destroy, fmu)
      expect(ability).to be_able_to(:download_shapefile, fmu)
      expect(ability).to be_able_to(:update, FmuOperator.new(fmu: fmu, operator: operator))
      expect(ability).not_to be_able_to(:update, FmuOperator.new(fmu: other_fmu, operator: other_operator))
      expect(ability).to be_able_to(:update, Sawmill.new(operator: operator))
      expect(Fmu.accessible_by(ability)).to include(fmu)
      expect(Fmu.accessible_by(ability)).not_to include(other_fmu)
      expect { FmuOperator.accessible_by(ability).to_a }.not_to raise_error
      expect { Sawmill.accessible_by(ability).to_a }.not_to raise_error
    end

    it "reads global producer settings without editing them" do
      expect(ability).to be_able_to(:read, RequiredOperatorDocumentGroup)
      expect(ability).not_to be_able_to(:update, RequiredOperatorDocumentGroup.new)
    end
  end

  describe "content" do
    let(:user) { create(:staff, permission_sets: %w[content]) }

    it { is_expected.to be_able_to(:manage, Page) }
    it { is_expected.to be_able_to(:manage, Faq) }
    it { is_expected.to be_able_to(:manage, Newsletter) }
    it { is_expected.to be_able_to(:manage, CountryLink) }
    it { is_expected.not_to be_able_to(:read, Observation) }
    it { is_expected.not_to be_able_to(:read, create(:admin)) }
  end
end
