FactoryBot.define do
  factory :activity do
    action { "task_created" }
    description { Faker::Lorem.sentence }
    metadata { { "ip_address" => Faker::Internet.ip_v4_address } }
    association :organization
    association :worker
    association :task

    trait :task_created do
      action { "task_created" }
    end

    trait :task_assigned do
      action { "task_assigned" }
    end

    trait :task_completed do
      action { "task_completed" }
    end

    trait :worker_login do
      action { "worker_login" }
      association :task, strategy: :null
    end
  end
end
