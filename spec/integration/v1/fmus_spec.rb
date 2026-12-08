require "rails_helper"

module V1
  describe "Fmus", type: :request do
    it_behaves_like "jsonapi-resources", Fmu, {
      show: {
        success_roles: %i[admin]
      },
      edit: {
        success_roles: %i[admin],
        failure_roles: %i[ngo],
        valid_params: {name: "Example fmu"},
        invalid_params: {name: nil},
        error_attributes: [422, 100, {name: ["can't be blank"]}]
      }
    }

    describe "Show" do
      let!(:fmu) { create(:fmu_geojson) }

      it "Is available without authentication" do
        get "/fmus/#{fmu.id}"

        expect(status).to eq(200)
        expect(JSON.parse(response.body)["data"]["id"]).to eq(fmu.id.to_s)
      end

      it "Returns a feature collection when format=geojson" do
        get "/fmus/#{fmu.id}?format=geojson"

        expect(status).to eq(200)
        json = JSON.parse(response.body)
        expect(json["type"]).to eq("FeatureCollection")
        expect(json["features"].count).to eq(1)
        expect(json["features"].first.dig("properties", "id")).to eq(fmu.id)
      end

      it "Merges imported attributes under the computed properties when format=geojson" do
        fmu.update!(geojson: fmu.geojson.merge("properties" => {"num_ccf" => "005/11", "fmu_name" => "stale"}))

        get "/fmus/#{fmu.id}?format=geojson"

        properties = JSON.parse(response.body)["features"].first["properties"]
        expect(properties).to include("num_ccf" => "005/11", "fmu_name" => fmu.name)
      end

      it "Returns 404 for an unknown fmu" do
        get "/fmus/0"

        expect(status).to eq(404)
      end
    end

    describe "Loading geometries" do
      before do
        2.times do
          operator = create(:operator)
          2.times { create(:fmu_operator, operator: operator, fmu: create(:fmu_geojson)) }
        end
      end

      def geometry_queries(path)
        queries = []
        callback = ->(*, payload) { queries << payload[:sql] if payload[:sql].include?('FROM "fmu_geometries"') }
        ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { get path }
        expect(status).to eq(200)
        queries.size
      end

      it "loads all geometries in one query when geojson is serialized" do
        expect(geometry_queries("/fmus")).to eq(1)
        expect(geometry_queries("/fmus?fields[fmus]=name,geojson")).to eq(1)
        expect(geometry_queries("/operators?include=fmus")).to eq(1)
      end

      it "does not load geometries when geojson is not requested" do
        expect(geometry_queries("/fmus?fields[fmus]=name")).to eq(0)
        expect(geometry_queries("/operators?include=fmus&fields[fmus]=name")).to eq(0)
      end
    end
  end
end
