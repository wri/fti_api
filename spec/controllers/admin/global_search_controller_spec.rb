require "rails_helper"

RSpec.describe Admin::GlobalSearchController, type: :controller do
  render_views

  let!(:operator) { create(:operator, name: "Searchable Timber") }
  let!(:other_user) { create(:user, first_name: "Searchable", last_name: "Person") }

  subject { get :index, params: {q: query} }

  context "when signed in as admin" do
    let(:admin) { create(:admin) }

    before { sign_in admin }

    context "with a text query" do
      let(:query) { "searchable" }

      it "returns matching records linked to their admin pages" do
        expect(subject).to be_successful
        expect(response.body).to include("Searchable Timber", admin_producer_path(operator))
        expect(response.body).to include("Searchable Person", admin_user_path(other_user))
      end
    end

    context "with an ID query" do
      let!(:observation) { create(:observation, is_active: false) }
      let(:query) { "##{observation.id}" }

      it "finds the record by ID" do
        expect(subject).to be_successful
        expect(response.body).to include(admin_observation_path(observation))
      end
    end

    context "with a resource name before the ID" do
      let!(:observation) { create(:observation) }
      let(:query) { "obs #{observation.id}" }

      it "finds the record in that resource" do
        expect(subject).to be_successful
        expect(response.body).to include(admin_observation_path(observation))
      end
    end

    context "with another resource name before the ID" do
      let!(:observation) { create(:observation) }
      let(:query) { "users #{observation.id}" }

      it "does not look the ID up in other resources" do
        expect(subject).to be_successful
        expect(response.body).not_to include(admin_observation_path(observation))
      end
    end

    context "with a resource name in the admin's language" do
      let(:admin) { create(:admin, locale: "fr") }
      let!(:government) { create(:government) }
      let(:query) { "entites #{government.id}" }

      it "matches the translated menu name without accents" do
        expect(subject).to be_successful
        expect(response.body).to include(admin_government_path(government))
      end
    end

    context "with a query that matches nothing" do
      let(:query) { "zzzz-nothing-matches" }

      it "returns an empty fragment" do
        expect(subject).to be_successful
        expect(response.body.strip).to be_empty
      end
    end

    context "with a query too short to search text" do
      let(:query) { "s" }

      it "returns an empty fragment" do
        expect(subject).to be_successful
        expect(response.body.strip).to be_empty
      end
    end
  end

  context "when signed in as bo_manager" do
    let(:bo_manager) { create(:bo_manager, first_name: "Searchable", last_name: "Manager") }
    let(:query) { "searchable" }

    before { sign_in bo_manager }

    it "returns only records the user can read" do
      expect(subject).to be_successful
      expect(response.body).to include("Searchable Timber", "Searchable Manager")
      expect(response.body).not_to include("Searchable Person")
    end
  end

  context "when signed in as a user without backoffice access" do
    let(:query) { "searchable" }

    before { sign_in create(:ngo) }

    it "does not return results" do
      expect(subject).to redirect_to(destroy_user_session_path)
    end
  end
end
