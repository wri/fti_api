require "rails_helper"

RSpec.describe "Ransack predicates" do
  describe "lteq_datetime" do
    let!(:noon) { create(:user, created_at: Time.zone.local(2020, 3, 10, 12)) }
    let!(:next_day) { create(:user, created_at: Time.zone.local(2020, 3, 11)) }

    it "includes the whole given day" do
      expect(User.ransack(created_at_lteq_datetime: "2020-03-10").result).to contain_exactly(noon)
      expect(User.ransack(created_at_lteq_datetime: Date.new(2020, 3, 10)).result).to contain_exactly(noon)
    end

    it "is ignored for a value that is not a date" do
      expect(User.ransack(created_at_lteq_datetime: "abc").result).to contain_exactly(noon, next_day)
    end
  end
end
