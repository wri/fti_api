# == Schema Information
#
# Table name: users
#
#  id                              :integer          not null, primary key
#  email                           :string
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  name                            :string
#  is_active                       :boolean          default(TRUE), not null
#  deactivated_at                  :datetime
#  permissions_request             :integer
#  permissions_accepted            :datetime
#  country_id                      :integer
#  reset_password_token            :string
#  reset_password_sent_at          :datetime
#  sign_in_count                   :integer          default(0), not null
#  current_sign_in_at              :datetime
#  last_sign_in_at                 :datetime
#  current_sign_in_ip              :inet
#  last_sign_in_ip                 :inet
#  encrypted_password              :string           default(""), not null
#  remember_created_at             :datetime
#  observer_id                     :integer
#  operator_id                     :integer
#  holding_id                      :integer
#  locale                          :string           default("en"), not null
#  first_name                      :string
#  last_name                       :string
#  organization_account            :boolean          default(FALSE), not null
#  should_change_password          :boolean          default(FALSE), not null
#  last_inactivity_warning_sent_at :datetime
#  last_activated_at               :datetime
#  failed_attempts                 :integer          default(0), not null
#  unlock_token                    :string
#  locked_at                       :datetime
#

FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "pepe#{n}@example.com" }

    password { "Supersecret1" }
    password_confirmation { |u| u.password }
    first_name { "Test" }
    last_name { "user" }
    is_active { true }

    transient do
      user_role { :user }
    end

    after(:build) do |random_user, evaluator|
      random_user.user_permission = UserPermission.new(user_role: evaluator.user_role)
    end

    factory :ngo do
      sequence(:email) { |n| "ngo#{n}@example.com" }

      first_name { "Test" }
      last_name { "ngo" }

      after(:build) do |random_ngo|
        random_ngo.observer ||= FactoryBot.create(:observer)
        random_ngo.user_permission = UserPermission.new(user_role: "ngo")
      end
    end

    factory :ngo_manager do
      sequence(:email) { |n| "ngo_manager#{n}@example.com" }

      first_name { "Test" }
      last_name { "ngo manager" }
      user_role { "ngo_manager" }

      after(:build) do |random_ngo|
        random_ngo.observer ||= FactoryBot.create(:observer)
      end
    end

    factory :operator_user do
      sequence(:email) { |n| "operator#{n}@example.com" }

      first_name { "Test" }
      last_name { "operator" }

      after(:build) do |random_operator|
        random_operator.operator ||= FactoryBot.create(:operator)
        random_operator.user_permission = UserPermission.new(user_role: "operator")
      end
    end

    factory :holding_user do
      sequence(:email) { |n| "holding#{n}@example.com" }
      first_name { "Test" }
      last_name { "holding" }
      user_role { "holding" }
    end

    factory :staff do
      sequence(:email) { |n| "staff#{n}@example.com" }
      user_role { "staff" }

      transient do
        permission_sets { [] }
        access_country_ids { [] }
      end

      after(:build) do |staff, evaluator|
        staff.user_permission.permission_sets = evaluator.permission_sets
        staff.user_permission.access_country_ids = evaluator.access_country_ids
      end
    end

    factory :government_user do
      sequence(:email) { |n| "gov#{n}@example.com" }

      first_name { "Test" }
      last_name { "government" }

      after(:build) do |random_gov_user|
        random_gov_user.country ||= FactoryBot.create(:country)
        random_gov_user.user_permission = UserPermission.new(user_role: "government")
      end
    end

    factory :admin do
      sequence(:email) { |n| "admin#{n}@example.com" }

      first_name { "Admin" }
      last_name { "user" }

      after(:build) do |random_admin|
        random_admin.user_permission = UserPermission.new(user_role: "admin")
      end
    end

    factory :webuser do
      sequence(:email) { |n| "webuser#{n}@example.com" }

      first_name { "Web" }
      last_name { "user" }

      after(:build) do |random_webuser|
        random_webuser.user_permission = UserPermission.new(user_role: "user")
      end
    end
  end
end
