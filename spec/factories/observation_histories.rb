# == Schema Information
#
# Table name: observation_histories
#
#  id                     :integer          not null, primary key
#  validation_status      :integer
#  observation_type       :integer
#  location_accuracy      :integer
#  severity_level         :integer
#  fmu_forest_type        :integer
#  observation_updated_at :datetime
#  observation_created_at :datetime
#  deleted_at             :datetime
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  observation_id         :integer
#  fmu_id                 :integer
#  category_id            :integer
#  subcategory_id         :integer
#  country_id             :integer
#  operator_id            :integer
#  hidden                 :boolean          default(FALSE), not null
#  is_active              :boolean          default(FALSE), not null
#
FactoryBot.define do
  factory :observation_history do
    observation
    country { observation.country }
    operator { observation.operator }
    observation_type { observation.observation_type }
    validation_status { "Created" }
    observation_updated_at { Time.zone.now }
    observation_created_at { observation_updated_at }
  end
end
