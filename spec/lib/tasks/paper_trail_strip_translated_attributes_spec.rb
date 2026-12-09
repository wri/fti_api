require "rails_helper"

Rails.application.load_tasks if Rake::Task.tasks.empty?

describe "paper_trail:strip_translated_attributes" do
  let(:task) { Rake::Task["paper_trail:strip_translated_attributes"] }

  def run_task = task.invoke

  after { task.reenable }

  def version(item_type: "Operator", event: "update", object: {"website" => nil, "details" => "New"}, object_changes: {"details" => [nil, nil], "updated_at" => %w[2020-01-01 2020-01-02]})
    PaperTrail::Version.create!(item_type: item_type, item_id: 1, event: event, object: object, object_changes: object_changes)
  end

  let!(:translation_only) { version }
  let!(:with_other_changes) { version(object_changes: {"details" => %w[Old New], "website" => [nil, "https://example.com"]}) }
  let!(:create_event) { version(event: "create", object: nil, object_changes: {"details" => [nil, "New"], "name" => [nil, "Op"]}) }
  let!(:without_changes) { version(object_changes: nil) }
  let!(:observation) { version(item_type: "Observation", object: {"details" => "D", "concern_opinion" => "C", "pv" => "x"}, object_changes: {"concern_opinion" => %w[B C], "pv" => [nil, "x"]}) }
  let!(:not_versioned_translations) { version(item_type: "Fmu", object: {"name" => "Kept"}, object_changes: {"name" => %w[Old Kept]}) }

  def snapshot = PaperTrail::Version.order(:id).pluck(:id, :object, :object_changes)

  it "only reports without FOR_REAL" do
    before = snapshot

    expect { run_task }.to output(a_string_including("DRY RUN", "Operator (details): 4 of 4 versions hold them, 1 of those have no other change and are deleted")).to_stdout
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

    it "removes translated attributes and keeps the rest" do
      expect(with_other_changes.reload.object).to eq("website" => nil)
      expect(with_other_changes.object_changes).to eq("website" => [nil, "https://example.com"])
      expect(create_event.reload.object_changes).to eq("name" => [nil, "Op"])
      expect(without_changes.reload.object).to eq("website" => nil)
      expect(observation.reload.object).to eq("pv" => "x")
      expect(observation.object_changes).to eq("pv" => [nil, "x"])
    end

    it "leaves models without versioned translations alone" do
      expect(not_versioned_translations.reload.object).to eq("name" => "Kept")
    end
  end
end
