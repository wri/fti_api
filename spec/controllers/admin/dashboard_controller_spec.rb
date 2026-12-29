# frozen_string_literal: true

require "rails_helper"

RSpec.describe Admin::DashboardController, type: :controller do
  render_views

  describe "POST change_language" do
    let(:staff) { create(:staff, locale: "en") }

    before { sign_in staff }

    it "lets staff change own language" do
      post :change_language, params: {locale: "fr"}

      expect(flash[:alert]).to be_nil
      expect(staff.reload.locale).to eq("fr")
    end
  end

  describe "GET index" do
    let(:page) { response.parsed_body }

    context "when signed in as observations QA staff" do
      let(:staff) { create(:staff, permission_sets: %w[observations_qa], access_country_ids: [create(:country).id]) }

      before do
        sign_in staff
        get :index
      end

      it "shows only menu links the staff can open" do
        expect(response).to be_successful
        expect(page.at_css(".c-nav a[href='#{admin_observations_path}']")).to be_present
        expect(page.at_css(".c-nav a[href='#{admin_pages_path}']")).to be_nil
        expect(page.at_css(".c-nav a[href='#{admin_operator_documents_path}']")).to be_nil
        expect(page.at_css(".c-nav a[href='#{admin_users_path}']")).to be_nil
      end

      it "hides admin-only panels" do
        expect(page.at_css(".dashboard-activity")).to be_nil
        expect(page.at_css(".dashboard-tools")).to be_nil
      end

      it "shows only tiles the staff can open" do
        expect(page.css(".dashboard-tile").size).to eq(1)
        expect(page.at_css("a.dashboard-tile[href^='#{admin_observations_path}']")).to be_present
      end
    end

    context "when signed in as private sector staff" do
      let(:country) { create(:country) }
      let(:staff) { create(:staff, permission_sets: %w[private_sector], access_country_ids: [country.id]) }
      let!(:document) { create(:operator_document, operator: create(:operator, country: country), force_status: "doc_pending") }
      let!(:other_document) { create(:operator_document, force_status: "doc_pending") }

      before do
        sign_in staff
        get :index
      end

      it "lists pending documents of access countries only" do
        expect(response).to be_successful
        expect(page.at_css("a[href='#{admin_operator_document_path(document)}']")).to be_present
        expect(page.at_css("a[href='#{admin_operator_document_path(other_document)}']")).to be_nil
        expect(page.at_css("a.dashboard-tile[href='#{admin_operator_documents_path(scope: :doc_pending)}'] .dashboard-tile__count").text).to eq("1")
      end
    end

    context "when signed in as admin" do
      let!(:document) { create(:operator_document_country, force_status: "doc_pending") }
      let!(:new_producer) { create(:operator, is_active: false) }

      before do
        create(:operator_document_country, force_status: "doc_valid")
        sign_in create(:admin)
        get :index
      end

      it "shows user management and admin-only panels" do
        expect(page.at_css(".c-nav a[href='#{admin_users_path}']")).to be_present
        expect(page.at_css(".dashboard-activity")).to be_present
        expect(page.at_css("form[action='#{admin_dashboard_deploy_portal_path}']")).to be_present
      end

      it "shows what waits for the admin" do
        expect(page.at_css("a.dashboard-tile[href='#{admin_operator_documents_path(scope: :doc_pending)}'] .dashboard-tile__count").text).to eq("1")
        expect(page.at_css(".dashboard-documents a[href='#{admin_operator_document_path(document)}']")).to be_present
        expect(page.at_css(".dashboard-registrations a[href='#{admin_producer_path(new_producer)}']")).to be_present
      end
    end
  end
end
