require "rails_helper"

Rails.application.load_tasks if Rake::Task.tasks.empty?

describe "paper_trail:strip_translated_attributes" do
  let(:task) { Rake::Task["paper_trail:strip_translated_attributes"] }

  def run_task = task.invoke

  after { task.reenable }

  def at(date) = Time.zone.parse(date)

  def version(item_type: "Operator", event: "update", created_at: at("2022-01-01"), object: {"website" => nil, "details" => "New"}, object_changes: {"details" => [nil, nil], "updated_at" => %w[2020-01-01 2020-01-02]})
    PaperTrail::Version.create!(item_type: item_type, item_id: 1, event: event, created_at: created_at, object: object, object_changes: object_changes)
  end

  # translation history of Operator#details and Observation#details starts in 2021; Observation#evidence_on_report has none
  let!(:operator_translation_history) { version(item_type: "Operator::Translation", created_at: at("2021-01-01"), object: {"details" => "Old"}, object_changes: {"details" => %w[Old New]}) }
  let!(:observation_translation_history) { version(item_type: "Observation::Translation", created_at: at("2021-01-01"), object: {"details" => "Old"}, object_changes: {"details" => %w[Old New]}) }

  let!(:translation_only) { version }
  let!(:with_other_changes) { version(object_changes: {"details" => %w[Old New], "website" => [nil, "https://example.com"]}) }
  let!(:create_event) { version(event: "create", object: nil, object_changes: {"details" => [nil, "New"], "name" => [nil, "Op"]}) }
  let!(:before_translation_history) { version(created_at: at("2020-06-01")) }
  let!(:observation) do
    version(item_type: "Observation",
      object: {"details" => "D", "evidence_on_report" => "E", "pv" => "x"},
      object_changes: {"details" => %w[C D], "evidence_on_report" => %w[F E], "pv" => [nil, "x"]})
  end
  let!(:observation_only_untranslated_change) do
    version(item_type: "Observation", object: {"details" => "D", "evidence_on_report" => "E"}, object_changes: {"details" => %w[C D], "evidence_on_report" => %w[F E]})
  end
  let!(:not_versioned_translations) { version(item_type: "Fmu", object: {"name" => "Kept"}, object_changes: {"name" => %w[Old Kept]}) }

  def snapshot = PaperTrail::Version.order(:id).pluck(:id, :object, :object_changes)

  it "only reports without FOR_REAL" do
    before = snapshot

    expect { run_task }.to output(a_string_including(
      "DRY RUN",
      "Operator: details from 2021-01-01",
      "3 of 4 versions hold them since, 1 of those have no other change and are deleted; 1 earlier versions keep them",
      "evidence_on_report from never (kept)"
    )).to_stdout
    expect(snapshot).to eq(before)
  end

  context "with FOR_REAL=true" do
    before do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("FOR_REAL").and_return("true")
    end

    before { expect { run_task }.to output(/RUNNING FOR REAL/).to_stdout }

    it "deletes update versions that only changed translated attributes" do
      expect(PaperTrail::Version.exists?(translation_only.id)).to be(false)
    end

    it "removes translated attributes from versions since their translation history began" do
      expect(with_other_changes.reload.object).to eq("website" => nil)
      expect(with_other_changes.object_changes).to eq("website" => [nil, "https://example.com"])
      expect(create_event.reload.object_changes).to eq("name" => [nil, "Op"])
    end

    it "keeps them in versions from before, as their only history" do
      expect(before_translation_history.reload.object).to eq("website" => nil, "details" => "New")
      expect(observation.reload.object).to eq("evidence_on_report" => "E", "pv" => "x")
      expect(observation.object_changes).to eq("evidence_on_report" => %w[F E], "pv" => [nil, "x"])
      expect(observation_only_untranslated_change.reload.object_changes).to eq("evidence_on_report" => %w[F E])
    end

    it "leaves translation versions and models without versioned translations alone" do
      expect(operator_translation_history.reload.object_changes).to eq("details" => %w[Old New])
      expect(not_versioned_translations.reload.object).to eq("name" => "Kept")
    end
  end
end
