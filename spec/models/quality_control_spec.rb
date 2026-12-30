# == Schema Information
#
# Table name: quality_controls
#
#  id              :bigint           not null, primary key
#  reviewable_type :string           not null
#  reviewable_id   :bigint           not null
#  reviewer_id     :bigint           not null
#  passed          :boolean          default(FALSE), not null
#  comment         :text
#  metadata        :jsonb
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  decision        :string           not null
#
require "rails_helper"

RSpec.describe QualityControl, type: :model do
  subject(:quality_control) { build(:quality_control) }

  it { is_expected.to be_valid }

  it "should be invalid without a reviewable" do
    subject.reviewable = nil
    subject.validate
    expect(subject.errors[:reviewable].size).to eq(1)
  end

  it "should be invalid without a reviewer" do
    subject.reviewer = nil
    subject.validate
    expect(subject.errors[:reviewer].size).to eq(1)
  end

  it "should be invalid without a comment if not passed" do
    subject = build(:quality_control, :not_passed, comment: nil)
    subject.validate
    expect(subject.errors[:comment].size).to eq(1)
  end

  describe "hooks" do
    let(:reviewable) { create(:observation, validation_status: "QC2 in progress") }
    subject(:quality_control) { build(:quality_control, reviewable: reviewable) }

    describe "on save" do
      it "should set the metadata" do
        expect(subject.metadata).to be_empty
        subject.save
        expect(subject.metadata).to_not be_empty
      end
    end

    describe "on create" do
      it "should update the reviewable qc status" do
        subject.save
        expect(reviewable.reload.validation_status).to eq("Ready for publication")
      end
    end
  end
end
