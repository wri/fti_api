# frozen_string_literal: true

require "rails_helper"

RSpec.describe Admin::DashboardController, type: :controller do
  describe "POST change_language" do
    let(:staff) { create(:staff, locale: "en") }

    before { sign_in staff }

    it "lets staff change own language" do
      post :change_language, params: {locale: "fr"}

      expect(flash[:alert]).to be_nil
      expect(staff.reload.locale).to eq("fr")
    end
  end
end
