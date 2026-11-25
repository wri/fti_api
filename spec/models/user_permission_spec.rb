# == Schema Information
#
# Table name: user_permissions
#
#  id              :integer          not null, primary key
#  user_id         :integer
#  user_role       :integer          default("user"), not null
#  permissions     :jsonb
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  permission_sets :string           default([]), not null, is an Array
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
      user_permission.permission_sets = ["", "content", "observations_qa", "content"]

      expect(user_permission).to be_valid
      expect(user_permission.permission_sets).to eq(%w[content observations_qa])
    end

    it "rejects unknown sets" do
      user_permission.user_role = "staff"
      user_permission.permission_sets = %w[everything]

      expect(user_permission).not_to be_valid
      expect(user_permission.errors[:permission_sets]).to be_present
    end

    it "clears sets for roles other than staff" do
      user_permission.user_role = "admin"
      user_permission.permission_sets = %w[content]

      expect(user_permission).to be_valid
      expect(user_permission.permission_sets).to be_empty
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
      let(:user) { create(:staff, qc1_observers: [@observer1]) }

      it { is_expected.to be_able_to(:manage, user) }

      it { is_expected.to be_able_to(:cru, QualityControl.new(reviewable: @observation1)) }
      it { is_expected.not_to be_able_to(:delete, QualityControl.new(reviewable: @observation1)) }
      it { is_expected.not_to be_able_to(:cru, QualityControl.new(reviewable: @observation2)) }
      it { is_expected.not_to be_able_to(:delete, QualityControl.new(reviewable: @observation2)) }
      it { is_expected.not_to be_able_to(:delete, QualityControl.new) }

      context "with a permissions override for users" do
        before { user.user_permission.update!(permissions: {user: {manage: {}}, severity: {cru: {}}}) }

        it { is_expected.to be_able_to(:update, user) }
        it { is_expected.not_to be_able_to(:update, create(:admin)) }
        it { is_expected.to be_able_to(:update, Severity.new) }
      end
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
