# == Schema Information
#
# Table name: user_permissions
#
#  id                 :integer          not null, primary key
#  user_id            :integer
#  user_role          :integer          default("user"), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  permission_sets    :string           default([]), not null, is an Array
#  access_country_ids :integer          default([]), not null, is an Array
#

require "rails_helper"
require "cancan/matchers"

RSpec.describe UserPermission, type: :model do
  subject(:user_permission) { build(:user_permission) }

  it "is valid with valid attributes" do
    expect(user_permission).to be_valid
  end

  describe "permission sets" do
    it "keeps known sets for staff, without blanks and duplicates" do
      user_permission.user_role = "staff"
      user_permission.permission_sets = ["", "private_sector", "observations_qa", "private_sector"]

      expect(user_permission).to be_valid
      expect(user_permission.permission_sets).to eq(%w[private_sector observations_qa])
    end

    it "rejects unknown sets" do
      user_permission.user_role = "staff"
      user_permission.permission_sets = %w[everything]

      expect(user_permission).not_to be_valid
      expect(user_permission.errors[:permission_sets]).to be_present
    end

    it "clears sets for roles other than staff" do
      user_permission.user_role = "admin"
      user_permission.permission_sets = %w[private_sector]

      expect(user_permission).to be_valid
      expect(user_permission.permission_sets).to be_empty
    end
  end

  describe "access countries" do
    let(:country) { create(:country) }

    it "keeps existing countries for staff, without blanks and duplicates" do
      user_permission.user_role = "staff"
      user_permission.access_country_ids = ["", country.id.to_s, country.id]

      expect(user_permission).to be_valid
      expect(user_permission.access_country_ids).to eq([country.id])
    end

    it "rejects unknown countries" do
      user_permission.user_role = "staff"
      user_permission.access_country_ids = [country.id, -1]

      expect(user_permission).not_to be_valid
      expect(user_permission.errors[:access_country_ids]).to be_present
    end

    it "clears countries for roles other than staff" do
      user_permission.user_role = "admin"
      user_permission.access_country_ids = [country.id]

      expect(user_permission).to be_valid
      expect(user_permission.access_country_ids).to be_empty
    end
  end

  # TODO: Add more tests for permissions
  describe "Permissions" do
    subject(:ability) { Ability.new(user) }

    before(:all) do
      @observer1 = create(:observer)
      @observer2 = create(:observer)

      report1 = create(:observation_report, observers: [@observer1])
      report2 = create(:observation_report, observers: [@observer2])
      @observation1 = create(:observation, observation_report: report1)
      @observation2 = create(:observation, observation_report: report2)
    end

    describe "staff" do
      let(:user) { create(:staff, permission_sets: %w[observations_qa], qc1_observers: [@observer1]) }

      it { is_expected.to be_able_to(:manage, user) }
      it { is_expected.not_to be_able_to(:update, create(:admin)) }

      # staff rights live in BackofficeAbility; the API only gives them their own account
      it { is_expected.not_to be_able_to(:update, @observation1) }
      it { is_expected.not_to be_able_to(:create, QualityControl.new(reviewable: @observation1)) }
    end

    describe "ngo_manager" do
      let(:user) { create(:ngo_manager, qc1_observers: [@observer1]) }

      it { is_expected.to be_able_to(:manage, user) }

      it { is_expected.not_to be_able_to(:manage, @observation1) }
      it { is_expected.to be_able_to(:update, @observation1) }
      it { is_expected.to be_able_to(:read, @observation1) }
      it { is_expected.not_to be_able_to(:manage, @observation2) }
      it { is_expected.not_to be_able_to(:update, @observation2) }
      it { is_expected.to be_able_to(:read, @observation2) }

      it { is_expected.to be_able_to(:cru, QualityControl.new(reviewable: @observation1)) }
      it { is_expected.not_to be_able_to(:delete, QualityControl.new(reviewable: @observation1)) }
      it { is_expected.not_to be_able_to(:cru, QualityControl.new(reviewable: @observation2)) }
      it { is_expected.not_to be_able_to(:delete, QualityControl.new(reviewable: @observation2)) }
      it { is_expected.not_to be_able_to(:delete, QualityControl.new) }
    end
  end
end
