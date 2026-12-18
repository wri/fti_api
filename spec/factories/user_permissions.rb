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

FactoryBot.define do
  factory :user_permission do
    user_role { 0 }

    after(:build) do |random_user_permission|
      random_user_permission.user ||= FactoryBot.create(:user)
    end
  end
end
