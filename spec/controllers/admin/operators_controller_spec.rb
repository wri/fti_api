require "rails_helper"

# Base specs for admin default actions are done in active_admin_spec.rb
RSpec.describe Admin::ProducersController, type: :controller do
  let(:admin) { create(:admin) }

  render_views

  before { sign_in admin }

  describe "GET show" do
    let!(:operator) { create(:operator, :with_documents, :with_sawmills) }

    subject { get :show, params: {id: operator.id} }

    it { is_expected.to be_successful }

    it "hides the sidebar lists that are empty" do
      subject
      expect(response.body).to include("sawmills_sidebar_section")
      expect(response.body).not_to include("fmus_sidebar_section", "observations_sidebar_section")
    end

    it "lists the documents with their status, the ones needing action first" do
      operator.operator_documents.first.update_columns(status: "doc_not_provided")
      create(:operator_document_fmu, operator: operator, force_status: "doc_pending")
      subject
      statuses = Capybara.string(response.body).all("#producer_documents tbody .status_tag").map(&:text)
      expect(statuses.size).to eq(operator.operator_documents.count)
      expect(statuses.first).to eq("Pending")
      expect(statuses.last).to eq("Not provided")
    end

    it "shows the observations list when all of them are deleted" do
      create(:observation, operator: operator, country: operator.country).destroy
      subject
      expect(response.body).to include("observations_sidebar_section")
    end
  end

  describe "PUT activate" do
    let!(:operator) { create(:operator, is_active: false) }

    before { put :activate, params: {id: operator.id} }

    it "is successful" do
      expect(flash[:notice]).to match("Producer activated")
      expect(operator.reload.is_active).to be(true)
    end
  end

  describe "PUT deactivate" do
    let!(:operator) { create(:operator, is_active: true) }

    before { put :deactivate, params: {id: operator.id} }

    it "is successful" do
      expect(flash[:notice]).to match("Producer deactivated")
      expect(operator.reload.is_active).to be(false)
    end
  end

  context "when signed in as private sector staff" do
    let(:country) { create(:country) }
    let(:other_country) { create(:country) }
    let(:staff) { create(:staff, permission_sets: %w[private_sector], access_country_ids: [country.id]) }
    let!(:operator) { create(:operator, country: country) }
    let!(:other_operator) { create(:operator, country: other_country) }

    before { sign_in staff }

    it "updates producers of access countries" do
      put :update, params: {id: operator.id, operator: {website: "https://example.com"}}

      expect(operator.reload.website).to eq("https://example.com")
    end

    it "cannot move a producer to another country" do
      put :update, params: {id: operator.id, operator: {country_id: other_country.id}}

      expect(response).to redirect_to(admin_dashboard_path)
      expect(operator.reload.country_id).to eq(country.id)
    end

    it "cannot open producers of other countries" do
      get :show, params: {id: other_operator.id}

      expect(response).to redirect_to(admin_dashboard_path)
    end

    it "opens the new form" do
      get :new

      expect(response).to be_successful
    end

    it "creates producers only in access countries" do
      expect {
        post :create, params: {operator: {name: "Other country producer", operator_type: "Logging company", country_id: other_country.id}}
      }.not_to change(Operator, :count)
      expect(response).to redirect_to(admin_dashboard_path)

      expect {
        post :create, params: {operator: {name: "Own country producer", operator_type: "Logging company", country_id: country.id}}
      }.to change(Operator, :count).by(1)
    end

    it "cannot delete producers" do
      delete :destroy, params: {id: operator.id}

      expect(response).to redirect_to(admin_dashboard_path)
      expect(Operator.exists?(operator.id)).to be(true)
    end
  end
end
