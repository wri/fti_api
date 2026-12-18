require "rails_helper"

# Base specs for admin default actions are done in active_admin_spec.rb
RSpec.describe Admin::ObservationReportsController, type: :controller do
  let(:admin) { create(:admin) }

  render_views

  before { sign_in admin }

  describe "DELETE really_destroy" do
    let!(:observation_report) { create(:observation_report) }

    subject { delete :really_destroy, params: {id: observation_report.id} }

    context "when report not soft deleted" do
      before do
        expect { subject }.not_to change { ObservationReport.unscoped.count }
      end

      it "displays error message to move to recycle bin first" do
        expect(flash[:notice]).to match("Report must be moved to recycle bin first!")
      end
    end

    context "when report soft deleted" do
      before do
        observation_report.destroy!
        expect { subject }.to change { ObservationReport.unscoped.count }.by(-1)
      end

      it "is successful" do
        expect(flash[:notice]).to match("Report removed!")
      end
    end
  end

  context "when signed in as observations QA staff" do
    let(:country) { create(:country) }
    let(:other_country) { create(:country) }
    let(:monitor) { create(:observer, countries: [country]) }
    let(:current_foreign_monitor) { create(:observer, countries: [other_country]) }
    let!(:other_monitor) { create(:observer, countries: [other_country]) }
    let(:report) { create(:observation_report, observers: [monitor, current_foreign_monitor]) }
    let(:staff) { create(:staff, permission_sets: %w[observations_qa], access_country_ids: [country.id]) }

    before do
      create(:observation, country: country, observation_report: report)
      sign_in staff
      get :edit, params: {id: report.id}
    end

    it "offers monitors of access countries and keeps the report's current monitors" do
      options = response.parsed_body.css("#observation_report_observer_ids option").map(&:text)
      expect(options).to include(monitor.name, current_foreign_monitor.name)
      expect(options).not_to include(other_monitor.name)
    end
  end
end
