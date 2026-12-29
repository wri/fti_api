# frozen_string_literal: true

require "rails_helper"

RSpec.describe Admin::DashboardController, type: :controller do
  render_views

  describe "GET index" do
    let(:page) { response.parsed_body }

    it "shows what waits for the admin" do
      document = create(:operator_document_country, force_status: "doc_pending")
      create(:operator_document_country, force_status: "doc_valid")
      new_producer = create(:operator, is_active: false)

      sign_in create(:admin)
      get :index

      expect(response).to be_successful
      expect(page.at_css("a.dashboard-tile[href='#{admin_operator_documents_path(scope: :doc_pending)}'] .dashboard-tile__count").text).to eq("1")
      expect(page.at_css(".dashboard-documents a[href='#{admin_operator_document_path(document)}']")).to be_present
      expect(page.at_css(".dashboard-registrations a[href='#{admin_producer_path(new_producer)}']")).to be_present
      expect(page.at_css("form[action='#{admin_dashboard_deploy_portal_path}']")).to be_present
    end

    it "hides the tools from bo managers" do
      sign_in create(:bo_manager)
      get :index

      expect(response).to be_successful
      expect(page.at_css(".dashboard-tile")).to be_present
      expect(page.at_css("form.button_to")).to be_nil
    end
  end

  describe "POST change_language" do
    let(:bo_manager) { create(:bo_manager, locale: "en") }

    before { sign_in bo_manager }

    it "lets bo_manager change own language" do
      post :change_language, params: {locale: "fr"}

      expect(flash[:alert]).to be_nil
      expect(bo_manager.reload.locale).to eq("fr")
    end
  end
end
