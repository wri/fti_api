# frozen_string_literal: true

require "rails_helper"

# == Schema Information
#
# Table name: operator_document_statistics
#
#  id                                  :integer          not null, primary key
#  date                                :date             not null
#  country_id                          :integer
#  required_operator_document_group_id :integer
#  fmu_forest_type                     :integer
#  document_type                       :string
#  valid_count                         :integer          default(0)
#  invalid_count                       :integer          default(0)
#  pending_count                       :integer          default(0)
#  not_provided_count                  :integer          default(0)
#  not_required_count                  :integer          default(0)
#  expired_count                       :integer          default(0)
#  created_at                          :datetime         not null
#  updated_at                          :datetime         not null
#
RSpec.describe OperatorDocumentStatistic, type: :model do
  let(:country) { create(:country) }
  let(:other_country) { create(:country) }
  let(:day) { 2.days.ago.to_date }

  def create_stat(date:, valid_count: 0, country: nil, group: nil, document_type: nil)
    described_class.create!(
      date: date,
      country: country,
      required_operator_document_group: group,
      document_type: document_type,
      valid_count: valid_count
    )
  end

  def create_document(status, **attributes)
    doc = travel_to(5.days.ago) { create(:operator_document_country, **attributes) }
    # later than creation, so the status change history is the latest one
    travel_to(4.days.ago) { doc.update!(status: status) }
    doc
  end

  describe ".at_date and .from_date" do
    before do
      create_stat(date: "2020-01-01", valid_count: 5, country: country)
      create_stat(date: "2020-01-05", valid_count: 3, country: country, document_type: "fmu")
      create_stat(date: "2020-01-02", valid_count: 7)
      create_stat(date: "2020-01-10", valid_count: 8, country: country)
    end

    it "returns stats after the date together with the latest stats per dimensions as of the date" do
      expect(described_class.at_date("2019-12-31")).to be_empty

      expect(described_class.at_date("2020-01-07").map { |r| [r.date, r.country_id, r.document_type, r.valid_count] }).to contain_exactly(
        [Date.parse("2020-01-07"), country.id, nil, 5],
        [Date.parse("2020-01-07"), country.id, "fmu", 3],
        [Date.parse("2020-01-07"), nil, nil, 7]
      )

      expect(described_class.from_date("2020-01-07").map { |r| [r.date, r.country_id, r.document_type, r.valid_count] }).to contain_exactly(
        [Date.parse("2020-01-07"), country.id, nil, 5],
        [Date.parse("2020-01-07"), country.id, "fmu", 3],
        [Date.parse("2020-01-07"), nil, nil, 7],
        [Date.parse("2020-01-10"), country.id, nil, 8]
      )
    end
  end

  describe ".by_country" do
    before do
      create_stat(date: "2020-01-01", country: country)
      create_stat(date: "2020-01-01", country: other_country)
      create_stat(date: "2020-01-01")
    end

    it "filters by country handling nil and null values" do
      expect(described_class.by_country(nil).count).to eq(3)
      expect(described_class.by_country("null").pluck(:country_id)).to eq([nil])
      expect(described_class.by_country(country.id.to_s).pluck(:country_id)).to eq([country.id])
    end
  end

  describe ".by_required_operator_document_group" do
    let(:group) { create(:required_operator_document_group) }
    let(:other_group) { create(:required_operator_document_group) }

    before do
      create_stat(date: "2020-01-01", group: group)
      create_stat(date: "2020-01-01", group: other_group)
      create_stat(date: "2020-01-01")
    end

    it "filters by single and multiple groups handling the null value" do
      expect(described_class.by_required_operator_document_group(group.id).pluck(:required_operator_document_group_id)).to eq([group.id])
      expect(described_class.by_required_operator_document_group("null").pluck(:required_operator_document_group_id)).to eq([nil])
      expect(described_class.by_required_operator_document_group("null", group.id).pluck(:required_operator_document_group_id)).to contain_exactly(nil, group.id)
    end
  end

  describe "#valid_and_expired_count" do
    it "sums valid and expired counts" do
      expect(described_class.new(valid_count: 2, expired_count: 3).valid_and_expired_count).to eq(5)
    end
  end

  describe ".generate_for_country_and_day" do
    it "counts document statuses of the given country, moving forward dates of unchanged stats" do
      doc = create_document("doc_valid")
      create_document("doc_pending") # different country
      doc_country = doc.required_operator_document.country
      group = doc.required_operator_document.required_operator_document_group

      described_class.generate_for_country_and_day(doc_country.id, day - 1)

      rollup = described_class.find_by(
        country: doc_country, required_operator_document_group: nil, document_type: nil, fmu_forest_type: nil
      )
      expect(rollup.date).to eq(day - 1)
      expect(rollup.valid_count).to eq(1)
      expect(rollup.pending_count).to eq(0)

      sliced = described_class.find_by(
        country: doc_country, required_operator_document_group: group, document_type: "country", fmu_forest_type: nil
      )
      expect(sliced.valid_count).to eq(1)

      # generating the next day with unchanged counts moves the dates forward
      expect {
        described_class.generate_for_country_and_day(doc_country.id, day)
      }.not_to change(described_class, :count)
      expect(described_class.where(country: doc_country).pluck(:date)).to all(eq(day))

      # nil country counts documents of all countries
      described_class.generate_for_country_and_day(nil, day)
      all_countries_rollup = described_class.find_by(
        country: nil, required_operator_document_group: nil, document_type: nil, fmu_forest_type: nil
      )
      expect(all_countries_rollup.valid_count).to eq(1)
      expect(all_countries_rollup.pending_count).to eq(1)
    end

    it "counts documents in the forest type slice of their fmu" do
      fmu_country = create(:country)
      operator = create(:operator, country: fmu_country, fa_id: "fa_id")
      fmu = create(:fmu, country: fmu_country, forest_type: ForestType::TYPES[:ufa][:index])
      create(:fmu_operator, fmu: fmu, operator: operator)
      rod = create(
        :required_operator_document_fmu,
        country: fmu_country,
        forest_types: [ForestType::TYPES[:ufa][:index]],
        disable_document_creation: true
      )

      doc = travel_to(5.days.ago) { create(:operator_document_fmu, operator: operator, fmu: fmu, required_operator_document_fmu: rod) }
      travel_to(4.days.ago) { doc.update!(status: "doc_valid") }

      described_class.generate_for_country_and_day(fmu_country.id, day)

      sliced = described_class.find_by(
        country: fmu_country,
        fmu_forest_type: "ufa",
        document_type: "fmu",
        required_operator_document_group: rod.required_operator_document_group
      )
      expect(sliced.valid_count).to eq(1)

      rollup = described_class.find_by(
        country: fmu_country, fmu_forest_type: nil, document_type: nil, required_operator_document_group: nil
      )
      expect(rollup.valid_count).to eq(1)
    end
  end

  describe ".generate_for_day" do
    it "counts every given country in a single call, without mixing their dimensions" do
      country_a = create(:country)
      country_b = create(:country)
      doc_a = create_document("doc_valid", operator: create(:operator, country: country_a))
      doc_b = create_document("doc_pending", operator: create(:operator, country: country_b))
      group_a = doc_a.required_operator_document.required_operator_document_group
      group_b = doc_b.required_operator_document.required_operator_document_group

      described_class.generate_for_day(day, [country_a.id, country_b.id, nil])

      rollup_a = described_class.find_by(
        country: country_a, required_operator_document_group: nil, document_type: nil, fmu_forest_type: nil
      )
      expect([rollup_a.valid_count, rollup_a.pending_count]).to eq([1, 0])

      rollup_b = described_class.find_by(
        country: country_b, required_operator_document_group: nil, document_type: nil, fmu_forest_type: nil
      )
      expect([rollup_b.valid_count, rollup_b.pending_count]).to eq([0, 1])

      all_countries_rollup = described_class.find_by(
        country: nil, required_operator_document_group: nil, document_type: nil, fmu_forest_type: nil
      )
      expect([all_countries_rollup.valid_count, all_countries_rollup.pending_count]).to eq([1, 1])

      # a country only gets slices of the groups its own documents belong to
      expect(described_class.where(country: country_a).distinct.pluck(:required_operator_document_group_id))
        .to contain_exactly(nil, group_a.id)
      expect(described_class.where(country: country_b).distinct.pluck(:required_operator_document_group_id))
        .to contain_exactly(nil, group_b.id)
    end

    it "replaces the stats of the day when delete_old is set" do
      doc = create_document("doc_valid")
      doc_country = doc.required_operator_document.country

      described_class.generate_for_day(day, [doc_country.id])
      rows = described_class.where(country: doc_country, date: day).count

      travel_to(3.days.ago) { doc.update!(status: "doc_expired") }

      expect {
        described_class.generate_for_day(day, [doc_country.id], delete_old: true)
      }.not_to change { described_class.where(country: doc_country, date: day).count }.from(rows)

      rollup = described_class.find_by(
        country: doc_country, required_operator_document_group: nil, document_type: nil, fmu_forest_type: nil
      )
      expect([rollup.valid_count, rollup.expired_count]).to eq([0, 1])
    end
  end
end
