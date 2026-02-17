FactoryBot.define do
  factory :worker do
    name { Faker::Name.name }
    description { Faker::Lorem.sentence }
    role { "executor" }
    status { "idle" }
    worker_type { "human" } # Default to human for backward compatibility
    capabilities { ["task_execution", "reporting"] }
    configuration { { "max_concurrent_tasks" => 5, "timezone" => "UTC" } }
    association :organization
    sequence(:email) { |n| "worker#{n}@quorom.local" }
    password { "password123" }
    password_confirmation { "password123" }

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
    
    trait :human do
      worker_type { "human" }
    end
    
    trait :ai_agent do
      worker_type { "ai_agent" }
      email { nil }
      password { nil }
      password_confirmation { nil }
    end
  end
end
