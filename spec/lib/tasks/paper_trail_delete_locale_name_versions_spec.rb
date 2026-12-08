require "rails_helper"

Rails.application.load_tasks if Rake::Task.tasks.empty?

describe "paper_trail:delete_locale_name_versions" do
  let(:task) { Rake::Task["paper_trail:delete_locale_name_versions"] }

  def run_task = task.invoke

  after { task.reenable }

  def version(item_type: "Fmu", event: "update", object: {"name" => "Lebama"}, object_changes: {})
    PaperTrail::Version.create!(item_type: item_type, item_id: 1, event: event, object: object, object_changes: object_changes)
  end

  let!(:fmu_new_locale) { version(object_changes: {"name" => [nil, "Lebama"]}) }
  let!(:fmu_new_locale_with_timestamp) { version(object_changes: {"name" => [nil, "Lebama"], "updated_at" => %w[2020-09-08 2020-09-09]}) }
  let!(:operator_new_locale) { version(item_type: "Operator", object_changes: {"name" => [nil, "Lebama"]}) }
  let!(:operator_with_other_changes) { version(item_type: "Operator", object_changes: {"name" => [nil, "Lebama"], "website" => [nil, "https://example.com"]}) }
  let!(:name_set) { version(object: {"name" => nil}, object_changes: {"name" => [nil, "Lebama"]}) }
  let!(:name_changed) { version(object_changes: {"name" => [nil, "Other"]}) }
  let!(:without_object) { version(object: nil, object_changes: {"name" => [nil, "Lebama"]}) }
  let!(:create_event) { version(event: "create", object: nil, object_changes: {"name" => [nil, "Lebama"]}) }
  let!(:other_model) { version(item_type: "Observer", object_changes: {"name" => [nil, "Lebama"]}) }

  let(:untouched) { [name_set, name_changed, without_object, create_event, other_model] }

  def snapshot = PaperTrail::Version.order(:id).pluck(:id, :object_changes)

  it "only reports without FOR_REAL" do
    before = snapshot

    expect { run_task }.to output(
      a_string_including(
        "DRY RUN",
        "Fmu: 2 of 6 versions to delete across 1 records, 0 to strip the name change from",
        "Operator: 1 of 2 versions to delete across 1 records, 1 to strip the name change from"
      )
    ).to_stdout
    expect(snapshot).to eq(before)
  end

  context "with FOR_REAL=true" do
    before do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("FOR_REAL").and_return("true")
    end

    it "deletes versions that only record the name the record already had" do
      expect { run_task }.to output(/Deleted 3 versions/).to_stdout

      expect(PaperTrail::Version.where(id: [fmu_new_locale, fmu_new_locale_with_timestamp, operator_new_locale])).to be_empty
    end

    it "strips that name change from versions with other changes" do
      expect { run_task }.to output(/Stripped the name change from 1 versions/).to_stdout

      expect(operator_with_other_changes.reload.object_changes).to eq("website" => [nil, "https://example.com"])
    end

    it "leaves real name changes and other models alone" do
      before = untouched.map { |v| [v.id, v.object_changes] }

      expect { run_task }.to output.to_stdout

      expect(untouched.map { |v| [v.id, v.reload.object_changes] }).to eq(before)
    end
  end
end
