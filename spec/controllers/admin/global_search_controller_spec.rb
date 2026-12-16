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

    context "with LIKE wildcards" do
      let!(:other_operator) { create(:operator, name: "Other Timber", fa_id: "FA-1") }
      let(:query) { "%%" }

      it "matches them literally" do
        expect(subject).to be_successful
        expect(response.body).not_to include("Other Timber")
      end
    end

    context "with a trailing backslash" do
      let(:query) { "timber\\" }

      it "does not fail" do
        expect(subject).to be_successful
      end
    end

    context "with an organization account" do
      let!(:organization_user) { create(:operator_user, operator:, first_name: nil, last_name: nil, organization_account: true) }
      let(:query) { "searchable timber" }

      it "matches it by its producer name" do
        expect(subject).to be_successful
        expect(response.body).to include(admin_user_path(organization_user))
      end
    end

    context "with a producer document" do
      let!(:document) { create(:operator_document_fmu, force_status: "doc_not_provided") }
      let(:query) { "##{document.id}" }

      it "shows the translated status" do
        expect(subject).to be_successful
        expect(response.body).to include(document.class.human_enum_name(:status, "doc_not_provided"))
        expect(response.body).not_to include("Doc not provided")
      end
    end
  end

  context "when not signed in" do
    it "answers a search request with 401, not the login page" do
      get :index, params: {q: "searchable"}, xhr: true
      expect(response).to have_http_status(:unauthorized)
    end
  end

  context "when signed in as staff" do
    let(:staff) do
      create(:staff, first_name: "Searchable", last_name: "Manager",
        permission_sets: %w[private_sector], responsible_for_countries: [operator.country])
    end
    let!(:other_operator) { create(:operator, name: "Searchable Elsewhere") }
    let(:query) { "searchable" }

    before { sign_in staff }

    it "returns only records the user can read" do
      expect(subject).to be_successful
      expect(response.body).to include("Searchable Timber", "Searchable Manager")
      expect(response.body).not_to include("Searchable Person", "Searchable Elsewhere")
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
