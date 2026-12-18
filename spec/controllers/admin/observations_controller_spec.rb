require "rails_helper"

# Base specs for admin default actions are done in active_admin_spec.rb
RSpec.describe Admin::ObservationsController, type: :controller do
  let(:admin) { create(:admin) }

  render_views

  before { sign_in admin }

  # maybe we should refactor all admin specs and remove common active_admin_spec.rb
  context "gov observation" do
    let!(:observation) { create(:gov_observation) }

    before do
      create(:observation_document, observations: [observation])
    end

    describe "GET index" do
      subject { get :index }

      it { is_expected.to be_successful }

      it "responds to csv" do
        get :index, format: :csv
        expect(response.body).to be_present # otherwise it does not invoke csv code
        expect(response.content_type).to include("text/csv")
      end
    end

    describe "GET show" do
      subject { get :show, params: {id: observation.id} }

      it { is_expected.to be_successful }
    end

    describe "GET edit" do
      subject { get :edit, params: {id: observation.id} }

      it { is_expected.to be_successful }
    end
  end

  describe "GET show without evidence" do
    it "says there are no documents" do
      get :show, params: {id: create(:observation).id}
      section = Capybara.string(response.body).find("#documents_sidebar_section")
      expect(section).to have_css(".empty", text: "None")
    end
  end

  describe "member actions" do
    describe "reject" do
      describe "GET reject" do
        let(:observation) { create(:observation) }

        before { get :reject, params: {id: observation.id}, xhr: true, format: :js }

        it "renders the reject form js for published observations and admins" do
          expect(response).to be_successful
        end

        context "when observation is not published" do
          let(:observation) { create(:observation, force_status: "Created") }

          it "shows a notice and reloads the page" do
            expect(response).to be_successful
            expect(flash[:notice]).to eq(I18n.t("active_admin.observations_page.observation_cannot_be_rejected"))
          end
        end

        context "when signed in as staff" do
          let(:monitor) { create(:observer) }
          let(:observation) { create(:observation, observation_report: create(:observation_report, observers: [monitor])) }
          let(:permission_sets) { %w[observations_qa] }
          let(:staff) { create(:staff, permission_sets: permission_sets, access_country_ids: [observation.country_id]) }

          before do
            sign_in staff
            get :reject, params: {id: observation.id}, xhr: true, format: :js
          end

          it "renders the reject form for observations of its countries" do
            expect(response).to be_successful
            expect(flash[:notice]).to be_nil
          end

          context "without observations QA" do
            let(:permission_sets) { [] }

            it "is denied" do
              expect(response).to redirect_to(admin_dashboard_path)
            end
          end
        end
      end

      describe "POST reject" do
        let(:observation) { create(:observation) }

        before { post :reject, params: {id: observation.id, quality_control: {comment: comment}}, xhr: true, format: :js }

        context "with a comment" do
          let(:comment) { "Does not meet requirements" }

          it "creates a rejected QualityControl" do
            expect(response).to be_successful
            qc = QualityControl.last
            expect(qc).to be_present
            expect(qc.passed).to be false
            expect(qc.decision).to eq("Rejected")
            expect(qc.comment).to eq(comment)
            expect(qc.reviewable).to eq(observation)
          end
        end

        context "without a comment" do
          let(:comment) { nil }

          it "does not create a QualityControl" do
            expect(QualityControl.where(reviewable: observation, decision: "Rejected").count).to eq(0)
          end
        end
      end
    end

    describe "PUT start_qc" do
      let(:status) { "Ready for QC2" }
      let(:responsible_qc1) { admin }
      let(:responsible_qc2) { admin }
      let(:observation) { create(:observation, force_status: status) }

      before do
        observation.observers.each { |o| o.update!(responsible_qc1: responsible_qc1, responsible_qc2: responsible_qc2) }
        put :start_qc, params: {id: observation.id}
      end

      context "when admin is responsible for QC2 and observation is Ready for QC2" do
        it "moves observation to QC2 in progress and redirects to new quality control" do
          expect(flash[:notice]).to match("Observation moved to QC in Progress")
          expect(observation.reload.validation_status).to eq("QC2 in progress")
          expect(response).to redirect_to(new_admin_quality_control_path(quality_control: {reviewable_id: observation.id, reviewable_type: "Observation"}))
        end
      end

      context "when admin is responsible for QC1 and observation is Ready for QC1" do
        let(:status) { "Ready for QC1" }

        it "moves observation to QC1 in progress and redirects to new quality control" do
          expect(flash[:notice]).to match("Observation moved to QC in Progress")
          expect(observation.reload.validation_status).to eq("QC1 in progress")
          expect(response).to redirect_to(new_admin_quality_control_path(quality_control: {reviewable_id: observation.id, reviewable_type: "Observation"}))
        end
      end

      context "when admin is not responsible for the observation's QC stage" do
        let(:responsible_qc1) { nil }
        let(:responsible_qc2) { nil }

        it "does not change the validation status and shows an alert" do
          expect(observation.reload.validation_status).to eq("Ready for QC2")
          expect(flash[:alert]).to be_present
        end
      end
    end

    describe "PUT force_translations" do
      let(:observation) { create(:observation, :with_translations) }

      it "calls force_translations on the observation" do
        expect(TranslationJob).to receive(:perform_later)
        put :force_translations, params: {id: observation.id}
      end

      it "reloads the page" do
        put :force_translations, params: {id: observation.id}
        expect(response).to redirect_to(admin_observation_path(observation))
      end
    end
  end

  describe "batch actions" do
    describe "hide" do
      let(:observation1) { create(:observation, :with_translations, validation_status: "QC2 in progress", hidden: false) }
      let(:observation2) { create(:gov_observation, :with_translations, validation_status: "Created", hidden: false) }
      let(:obs_ids) { [observation1.id, observation2.id] }

      before do
        post :batch_action,
          params: {
            batch_action: "hide",
            collection_selection: obs_ids
          }
      end

      it "is successful" do
        expect(observation1.reload.hidden).to eq(true)
        expect(observation2.reload.hidden).to eq(true)
        expect(flash[:notice]).to match("Documents hidden!")
      end
    end

    describe "unhide" do
      let(:observation1) { create(:observation, :with_translations, validation_status: "QC2 in progress", hidden: true) }
      let(:observation2) { create(:gov_observation, :with_translations, validation_status: "Created", hidden: true) }
      let(:obs_ids) { [observation1.id, observation2.id] }

      before do
        post :batch_action,
          params: {
            batch_action: "unhide",
            collection_selection: obs_ids
          }
      end

      it "is successful" do
        expect(observation1.reload.hidden).to eq(false)
        expect(observation2.reload.hidden).to eq(false)
        expect(flash[:notice]).to match("Documents unhidden!")
      end
    end
  end

  context "when signed in as observations QA staff" do
    let(:country) { create(:country) }
    let(:other_country) { create(:country) }
    let!(:observation) { create(:observation, country: country, operator: create(:operator, country: country)) }
    let!(:other_observation) { create(:observation, country: other_country, operator: create(:operator, country: other_country)) }
    let(:staff) { create(:staff, permission_sets: %w[observations_qa], access_country_ids: [country.id]) }

    before do
      sign_in staff
      get :index
    end

    it "offers only access countries and their producers in filters" do
      page = response.parsed_body
      expect(page.css("#q_country_id option").map(&:text)).to include(country.name)
      expect(page.css("#q_country_id option").map(&:text)).not_to include(other_country.name)
      expect(page.css("#q_operator_id option").map(&:text)).to include(observation.operator.name)
      expect(page.css("#q_operator_id option").map(&:text)).not_to include(other_observation.operator.name)
    end

    it "does not offer user filters" do
      expect(response.parsed_body.at_css("#q_user_id")).to be_nil
      expect(response.parsed_body.at_css("#q_modified_user_id")).to be_nil
    end
  end
end
