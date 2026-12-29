# frozen_string_literal: true

require "rails_helper"

RSpec.describe AdminDashboard do
  subject(:dashboard) { described_class.new }

  describe "#expiring_documents" do
    it "counts valid documents expiring in 30 days and finds the busiest day" do
      {3 => 1, 5 => 2, 40 => 1}.each do |days, count|
        create_list(:operator_document_country, count, force_status: "doc_valid", expire_date: Time.zone.today + days)
      end
      create(:operator_document_country, force_status: "doc_pending", expire_date: Time.zone.today + 3)

      expect(dashboard.expiring_documents).to have_attributes(count: 3, peak_date: Time.zone.today + 5, peak_count: 2)
    end
  end

  describe "#registrations" do
    it "lists new accounts and producers, newest first, without accounts deactivated later" do
      user = create(:user, is_active: false, created_at: 2.days.ago)
      create(:user, is_active: false, sign_in_count: 3)
      producer = create(:operator, is_active: false, created_at: 1.day.ago)

      expect(dashboard.registrations([User, Operator, Observer])).to eq([producer, user])
      expect(dashboard.registrations([User])).to eq([user])
    end
  end

  describe "#documents_by_country" do
    it "takes the latest statistics and the change of valid documents" do
      country = create(:country, is_active: true)
      {40 => 1, 20 => 5, 1 => 8}.each do |days, valid|
        OperatorDocumentStatistic.create!(country: country, date: days.days.ago, valid_count: valid, expired_count: 2)
      end

      expect(dashboard.documents_by_country).to contain_exactly(have_attributes(country: country, total: 10, valid_change: 3))
    end
  end

  describe "#recent_activity", versioning: true do
    it "groups changes of one author to the same kind of records" do
      author = create(:admin)
      monitors = create_list(:observer, 4)
      PaperTrail::Version.delete_all
      PaperTrail.request(whodunnit: author.id) { monitors.each { it.update!(is_active: false) } }

      expect(dashboard.recent_activity).to contain_exactly(
        have_attributes(author: author, event: "update", item_type: "Observer", count: 4, items: monitors.last(3).reverse)
      )
    end
  end
end
