FactoryBot.define do
  factory :organization do
    name { Faker::Company.name }
    slug { name.parameterize }
    settings { { "theme" => "default", "notifications_enabled" => true } }

    trait :inactive do
      settings { { "active" => false } }
    end
  end
end
