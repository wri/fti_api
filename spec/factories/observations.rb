# == Schema Information
#
# Table name: observations
#
#  id                                 :integer          not null, primary key
#  severity_id                        :integer
#  observation_type                   :integer          not null
#  user_id                            :integer
#  publication_date                   :datetime
#  country_id                         :integer
#  operator_id                        :integer
#  pv                                 :string
#  is_active                          :boolean          default(TRUE), not null
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  lat                                :decimal(, )
#  lng                                :decimal(, )
#  fmu_id                             :integer
#  subcategory_id                     :integer
#  validation_status                  :integer          default("Created"), not null
#  observation_report_id              :integer
#  actions_taken                      :text
#  modified_user_id                   :integer
#  law_id                             :integer
#  location_information               :string
#  is_physical_place                  :boolean          default(TRUE), not null
#  evidence_type                      :integer
#  location_accuracy                  :integer
#  hidden                             :boolean          default(FALSE), not null
#  admin_comment                      :text
#  monitor_comment                    :text
#  deleted_at                         :datetime
#  locale                             :string
#  non_concession_activity            :boolean          default(FALSE), not null
#  details                            :text
#  concern_opinion                    :text
#  litigation_status                  :string
#  deleted_at                         :datetime
#  details_translated_from            :string
#  concern_opinion_translated_from    :string
#  litigation_status_translated_from  :string
#  evidence_on_report                 :string
#  evidence_on_report_translated_from :string
#

FactoryBot.define do
  factory :observation, class: "Observation" do
    country
    subcategory
    observation_report
    law
    user { build(:ngo_manager) }
    severity { build(:severity, subcategory: subcategory) }
    operator { create(:operator, country: country) }
    observation_type { "operator" }
    is_active { true }
    validation_status { "Published (no comments)" }
    evidence_type { "No evidence" }
    is_physical_place { true }
    non_concession_activity { false }
    lng { 12.2222 }
    lat { 12.3333 }

    transient do
      force_status { nil }
    end

    factory :created_observation, class: "Observation" do
      validation_status { "Created" }
    end

    after(:build) do |observation|
      # TODO: maybe that should be in the model?
      observation.observers = [observation.user.observer] if observation.observers.empty? || observation.observation_report.nil?
    end

    after(:create) do |observation, evaluator|
      observation.update(validation_status: evaluator.force_status) if evaluator.force_status
    end
  end

  factory :gov_observation, class: "Observation" do
    country
    subcategory { build(:subcategory) }
    severity { build(:severity, subcategory: subcategory) }
    observation_report { build(:observation_report) }
    governments { build_list(:government, 2) }
    user { build(:admin) }
    observation_type { "government" }
    validation_status { "Published (no comments)" }
    evidence_type { "No evidence" }
    is_active { true }
    publication_date { DateTime.now.yesterday.to_date }
  end

  trait :with_failed_qc do
    quality_controls { [build(:quality_control, :not_passed)] }
  end

  trait :with_passed_qc do
    quality_controls { [build(:quality_control, :passed)] }
  end

  trait :with_translations do
    details { "details" }
    concern_opinion { "concern opinion" }
    litigation_status { "litigation status" }
  end
end
