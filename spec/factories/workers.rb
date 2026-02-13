FactoryBot.define do
  factory :worker do
    name { Faker::Name.name }
    description { Faker::Lorem.sentence }
    role { "executor" }
    status { "idle" }
    capabilities { ["task_execution", "reporting"] }
    configuration { { "max_concurrent_tasks" => 5, "timezone" => "UTC" } }
    association :organization

    trait :admin do
      role { "admin" }
    end

    trait :operator do
      role { "operator" }
    end

    trait :executor do
      role { "executor" }
    end

    trait :viewer do
      role { "viewer" }
    end

    trait :active do
      status { "active" }
    end

    trait :offline do
      status { "offline" }
    end

    trait :with_api_key do
      after(:create) do |worker|
        worker.generate_api_key
      end
    end
  end
end
