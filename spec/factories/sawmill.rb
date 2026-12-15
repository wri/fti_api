FactoryBot.define do
  factory :sawmill do
    sequence(:name) { |n| "Sawmill#{n}" }
    lat { 3.87 }
    lng { 11.52 }

    after(:build) do |random_sawmill|
      random_sawmill.operator ||= FactoryBot.create :operator
    end
  end
end
