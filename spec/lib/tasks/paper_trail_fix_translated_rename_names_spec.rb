require "rails_helper"

Rails.application.load_tasks if Rake::Task.tasks.empty?

describe "paper_trail:fix_translated_rename_names" do
  let(:task) { Rake::Task["paper_trail:fix_translated_rename_names"] }

  def run_task = task.invoke

  after { task.reenable }

  def version(item_type: "Fmu", object: {"name" => "New", "forest_type" => 1}, object_changes: {"name" => %w[Old New]})
    PaperTrail::Version.create!(item_type: item_type, item_id: 1, event: "update", object: object, object_changes: object_changes)
  end

  let!(:fmu_rename) { version }
  let!(:operator_rename) { version(item_type: "Operator") }
  let!(:correct_rename) { version(object: {"name" => "Old"}) }
  let!(:name_from_nil) { version(object_changes: {"name" => [nil, "New"]}) }
  let!(:other_model) { version(item_type: "Observer") }

  def stored_names = [fmu_rename, operator_rename, correct_rename, name_from_nil, other_model].map { |v| v.reload.object["name"] }

  it "only reports without FOR_REAL" do
    expect { run_task }.to output(a_string_including("DRY RUN", "Fmu: 1 versions storing the new name", "Operator: 1 versions storing the new name")).to_stdout
    expect(stored_names).to eq(%w[New New Old New New])
  end

  context "with FOR_REAL=true" do
    before do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("FOR_REAL").and_return("true")
    end

    it "stores the name before the rename and keeps the rest of the stored state" do
      expect { run_task }.to output(/Updated 2 versions/).to_stdout

      expect(stored_names).to eq(%w[Old Old Old New New])
      expect(fmu_rename.object["forest_type"]).to eq(1)
    end
  end
end
