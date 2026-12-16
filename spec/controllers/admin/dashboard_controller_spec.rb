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

    context "when signed in as content staff" do
      let(:staff) { create(:staff, permission_sets: %w[content]) }

      before do
        sign_in staff
        get :index
      end

      it "shows only menu links the staff can open" do
        expect(response).to be_successful
        expect(page.at_css(".c-nav a[href='#{admin_pages_path}']")).to be_present
        expect(page.at_css(".c-nav a[href='#{admin_faqs_path}']")).to be_present
        expect(page.at_css(".c-nav a[href='#{admin_observations_path}']")).to be_nil
        expect(page.at_css(".c-nav a[href='#{admin_operator_documents_path}']")).to be_nil
        expect(page.at_css(".c-nav a[href='#{admin_users_path}']")).to be_nil
      end

      it "hides admin-only panels" do
        expect(response.body).not_to include(I18n.t("active_admin.dashboard_page.new_user_accounts"))
        expect(response.body).not_to include(I18n.t("active_admin.dashboard_page.recently_updated_content"))
        expect(response.body).not_to include(I18n.t("active_admin.dashboard_page.deploy_portal.portal"))
      end
    end

    context "when signed in as private sector staff" do
      let(:country) { create(:country) }
      let(:staff) { create(:staff, permission_sets: %w[private_sector], responsible_for_countries: [country]) }
      let!(:document) { create(:operator_document, operator: create(:operator, country: country), force_status: "doc_pending") }
      let!(:other_document) { create(:operator_document, force_status: "doc_pending") }

      before do
        sign_in staff
        get :index
      end

      it "lists pending documents of responsible countries only" do
        expect(response).to be_successful
        expect(page.at_css("a[href='#{admin_operator_document_path(document)}']")).to be_present
        expect(page.at_css("a[href='#{admin_operator_document_path(other_document)}']")).to be_nil
      end
    end

    context "when signed in as admin" do
      before do
        sign_in create(:admin)
        get :index
      end

      it "shows user management and admin-only panels" do
        expect(page.at_css(".c-nav a[href='#{admin_users_path}']")).to be_present
        expect(response.body).to include(I18n.t("active_admin.dashboard_page.recently_updated_content"))
      end
    end
  end
end
