# frozen_string_literal: true

require "rails_helper"

RSpec.describe Admin::UsersController, type: :controller do
  let(:admin) { create(:admin) }
  let!(:user) { create(:user) }

  render_views

  context "when signed in as admin" do
    before { sign_in admin }

    describe "PUT unlock" do
      before do
        user.lock_access!(send_instructions: false)
        put :unlock, params: {id: user.id}
      end

      it "unlocks the user" do
        expect(flash[:notice]).to eq(I18n.t("active_admin.shared.user_unlocked"))
        expect(user.reload).not_to be_access_locked
        expect(user.failed_attempts).to eq(0)
        expect(user.unlock_token).to be_nil
      end
    end

    describe "GET index" do
      before { user.lock_access!(send_instructions: false) }

      it "includes the Locked scope" do
        get :index, params: {scope: "access_locked"}

        expect(response).to be_successful
        expect(response.body).to include(user.email)
        expect(response.body).to include(I18n.t("active_admin.shared.locked"))
        expect(response.body).to include(I18n.t("active_admin.shared.unlock"))
      end
    end

    describe "PUT update" do
      it "changes role and active status of another user" do
        put :update, params: {id: user.id, user: {is_active: false, user_permission_attributes: {id: user.user_permission.id, user_role: "staff"}}}

        user.reload
        expect(user.user_permission.user_role).to eq("staff")
        expect(user.is_active).to be(false)
      end

      it "assigns permission sets and access countries to staff" do
        country = create(:country)
        put :update, params: {id: user.id, user: {user_permission_attributes: {id: user.user_permission.id, user_role: "staff", permission_sets: ["", "observations_qa", "private_sector"], access_country_ids: ["", country.id]}}}

        expect(user.reload.user_permission.permission_sets).to eq(%w[observations_qa private_sector])
        expect(user.user_permission.access_country_ids).to eq([country.id])
      end

      it "ignores own role and active status" do
        put :update, params: {id: admin.id, user: {first_name: "Changed", is_active: false, user_permission_attributes: {id: admin.user_permission.id, user_role: "user"}}}

        admin.reload
        expect(admin.first_name).to eq("Changed")
        expect(admin.user_permission.user_role).to eq("admin")
        expect(admin.is_active).to be(true)
      end
    end

    describe "GET edit" do
      it "shows role, permission sets and active inputs for another user" do
        get :edit, params: {id: user.id}

        page = response.parsed_body
        expect(page.at_css("select#user_user_permission_attributes_user_role")["disabled"]).to be_nil
        expect(page.css("#user_user_permission_attributes_permission_sets_input input[type=checkbox]").size).to eq(UserPermission::PERMISSION_SETS.size)
        expect(page.at_css("#user_is_active")).to be_present
      end

      it "shows own role and permission sets as disabled and hides active input" do
        get :edit, params: {id: admin.id}

        page = response.parsed_body
        expect(page.at_css("select#user_user_permission_attributes_user_role")["disabled"]).to eq("disabled")
        expect(page.css("#user_user_permission_attributes_permission_sets_input input[type=checkbox]")).to all(satisfy { it["disabled"] == "disabled" })
        expect(page.at_css("#user_is_active")).to be_nil
      end
    end
  end

  context "when signed in as staff" do
    let(:staff) { create(:staff) }

    before { sign_in staff }

    it "can edit own profile without privileged inputs" do
      get :edit, params: {id: staff.id}

      expect(response).to be_successful
      expect(response.body).not_to include("user_user_permission_attributes_user_role")
      expect(response.body).not_to include("user_is_active")
      expect(response.body).not_to include("user_document_notification_country_ids")
      expect(response.body).not_to include("user_qc1_observer_ids")
    end

    it "cannot change own role or privileged attributes" do
      country = create(:country)
      put :update, params: {id: staff.id, user: {
        first_name: "Changed",
        document_notification_country_ids: [country.id],
        user_permission_attributes: {id: staff.user_permission.id, user_role: "admin", permission_sets: %w[private_sector]}
      }}

      staff.reload
      expect(staff.first_name).to eq("Changed")
      expect(staff.user_permission.user_role).to eq("staff")
      expect(staff.user_permission.permission_sets).to be_empty
      expect(staff.document_notification_countries).to be_empty
    end

    it "cannot update another user" do
      put :update, params: {id: admin.id, user: {email: "taken-over@example.com"}}

      expect(response).to redirect_to(admin_dashboard_path)
      expect(admin.reload.email).not_to eq("taken-over@example.com")
    end

    it "lists only itself" do
      get :index

      expect(response).to be_successful
      expect(response.body).to include(staff.email)
      expect(response.body).not_to include(admin.email)
    end
  end
end
