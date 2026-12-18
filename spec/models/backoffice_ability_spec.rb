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
    let(:user) { create(:staff, is_active: false, permission_sets: %w[observations_qa]) }

    it { is_expected.not_to be_able_to(:read, dashboard) }
    it { is_expected.not_to be_able_to(:read, Page) }
  end

  describe "staff with a permission set that no longer exists" do
    let(:user) { create(:staff, permission_sets: %w[observations_qa]).tap { it.user_permission.update_columns(permission_sets: %w[removed_set]) } }

    it "ignores it" do
      expect { ability }.not_to raise_error
      expect(ability).to be_able_to(:read, dashboard)
    end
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
    let(:country) { create(:country) }
    let(:other_country) { create(:country) }
    let(:assigned_monitor) { create(:observer, countries: [country]) }
    let(:other_monitor) { create(:observer, countries: [other_country]) }
    let(:user) { create(:staff, permission_sets: %w[observations_qa], access_country_ids: [country.id], qc1_observers: [assigned_monitor]) }
    let!(:observation) { create(:observation, country: country, observation_report: create(:observation_report, observers: [assigned_monitor])) }
    let!(:unassigned_observation) { create(:observation, country: country, observation_report: create(:observation_report, observers: [other_monitor])) }
    let!(:other_country_observation) { create(:observation, country: other_country, observation_report: create(:observation_report, observers: [assigned_monitor])) }

    it "reads and edits observations of its countries only" do
      %i[read update reject force_translations].each do |action|
        expect(ability).to be_able_to(action, observation), action.to_s
        expect(ability).to be_able_to(action, unassigned_observation), action.to_s
        expect(ability).not_to be_able_to(action, other_country_observation), action.to_s
      end
      expect(Observation.accessible_by(ability)).to contain_exactly(observation, unassigned_observation)
    end

    it "starts QC only on observations of its countries from monitors it is assigned to" do
      expect(ability).to be_able_to(:start_qc, observation)
      expect(ability).not_to be_able_to(:start_qc, unassigned_observation)
      expect(ability).not_to be_able_to(:start_qc, other_country_observation)
    end

    it "scopes reports and evidence by the countries of their observations" do
      evidence = create(:observation_document, observation_report: observation.observation_report)
      other_evidence = create(:observation_document, observation_report: other_country_observation.observation_report)

      expect(ability).to be_able_to(:update, observation.observation_report)
      expect(ability).not_to be_able_to(:read, other_country_observation.observation_report)
      expect(ObservationReport.accessible_by(ability)).to contain_exactly(observation.observation_report, unassigned_observation.observation_report)
      expect(ObservationDocument.accessible_by(ability)).to include(evidence)
      expect(ObservationDocument.accessible_by(ability)).not_to include(other_evidence)
    end

    it "reads monitors working in its countries without editing them" do
      expect(Observer.accessible_by(ability)).to include(assigned_monitor)
      expect(Observer.accessible_by(ability)).not_to include(other_monitor)
      expect(ability).not_to be_able_to(:update, assigned_monitor)
    end

    it "cannot delete, restore or hide observations" do
      %i[destroy really_destroy restore batch_action].each do |action|
        expect(ability).not_to be_able_to(action, observation), action.to_s
      end
    end

    it "creates quality controls only as reviewer of assigned observations in QC in its countries" do
      [observation, other_country_observation].each { it.update_columns(validation_status: "QC1 in progress") }

      expect(ability).to be_able_to(:create, QualityControl.new(reviewable: observation, reviewer: user))
      expect(ability).not_to be_able_to(:create, QualityControl.new(reviewable: observation, reviewer: create(:admin)))
      expect(ability).not_to be_able_to(:create, QualityControl.new(reviewable: other_country_observation, reviewer: user))
    end

    it "does not get other areas or statistics" do
      [OperatorDocument, Page, ObservationStatistic, ObservationReportStatistic].each do |klass|
        expect(ability).not_to be_able_to(:read, klass), klass.name
      end
    end
  end

  describe "staff without access countries" do
    let(:user) { create(:staff, permission_sets: %w[observations_qa private_sector], document_notification_countries: [create(:country)]) }

    before do
      create(:observation)
      create(:operator_document)
    end

    it "sees no country-scoped data, even for countries it gets notifications for" do
      expect(Observation.accessible_by(ability)).to be_empty
      expect(OperatorDocument.accessible_by(ability)).to be_empty
      expect(Operator.accessible_by(ability)).to be_empty
    end
  end

  describe "private_sector documents" do
    let(:country) { create(:country) }
    let(:other_country) { create(:country) }
    let(:operator) { create(:operator, country: country) }
    let(:other_operator) { create(:operator, country: other_country) }
    let!(:document) { create(:operator_document, operator: operator, force_status: "doc_pending") }
    let!(:other_document) { create(:operator_document, operator: other_operator, force_status: "doc_pending") }
    let(:user) { create(:staff, permission_sets: %w[private_sector], access_country_ids: [country.id], document_notification_countries: [other_country]) }

    it "reviews documents of its access countries only, not of countries it gets notifications for" do
      %i[read update approve reject perform_qc batch_action].each do |action|
        expect(ability).to be_able_to(action, document), action.to_s
        expect(ability).not_to be_able_to(action, other_document), action.to_s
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
    let(:user) { create(:staff, permission_sets: %w[private_sector], access_country_ids: [country.id], document_notification_countries: [other_country]) }

    it "manages producers of its countries without deleting them" do
      %i[read update activate deactivate].each do |action|
        expect(ability).to be_able_to(action, operator), action.to_s
        expect(ability).not_to be_able_to(action, other_operator), action.to_s
      end
      expect(ability).not_to be_able_to(:destroy, operator)
      expect(Operator.accessible_by(ability)).to include(operator)
      expect(Operator.accessible_by(ability)).not_to include(other_operator)
    end

    it "opens new forms but creates only in its countries" do
      expect(ability).to be_able_to(:new, Operator.new)
      expect(ability).to be_able_to(:create, Operator.new(country: country))
      expect(ability).not_to be_able_to(:create, Operator.new(country: other_country))
    end

    it "manages FMUs and allocations of its countries" do
      expect(ability).to be_able_to(:update, fmu)
      expect(ability).not_to be_able_to(:update, other_fmu)
      expect(ability).not_to be_able_to(:destroy, fmu)
      expect(ability).to be_able_to(:download_shapefile, fmu)
      expect(ability).to be_able_to(:update, FmuOperator.new(fmu: fmu, operator: operator))
      expect(ability).not_to be_able_to(:update, FmuOperator.new(fmu: other_fmu, operator: other_operator))
      expect(Fmu.accessible_by(ability)).to include(fmu)
      expect(Fmu.accessible_by(ability)).not_to include(other_fmu)
      expect { FmuOperator.accessible_by(ability).to_a }.not_to raise_error
    end

    it "does not see sawmills, protected areas or countries" do
      [Sawmill, ProtectedArea, Country].each do |klass|
        expect(ability).not_to be_able_to(:read, klass), klass.name
      end
      expect(ability).not_to be_able_to(:update, Sawmill.new(operator: operator))
    end

    it "reads global producer settings without editing them" do
      expect(ability).to be_able_to(:read, RequiredOperatorDocumentGroup)
      expect(ability).not_to be_able_to(:update, RequiredOperatorDocumentGroup.new)
    end

    it "does not read statistics" do
      expect(ability).not_to be_able_to(:read, OperatorDocumentStatistic)
    end
  end

  describe "content" do
    let(:user) { create(:staff, permission_sets: UserPermission::PERMISSION_SETS) }

    it "is managed by admins only" do
      [Page, PageSection, Faq, Tutorial, HowTo, Newsletter, Partner, Donor, AboutPageEntry, CountryLink, CountryVpa, Tool, UploadedDocument].each do |klass|
        expect(ability).not_to be_able_to(:read, klass), klass.name
      end
    end
  end
end
