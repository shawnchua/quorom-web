FactoryBot.define do
  factory :task do
    title { Faker::Lorem.sentence }
    description { Faker::Lorem.paragraph }
    status { "pending" }
    priority { "medium" }
    due_date { 1.week.from_now }
    recurrence_rule { nil }
    metadata { { "source" => "api", "tags" => [] } }
    association :organization
    association :creator_worker, factory: :worker

    trait :pending do
      status { "pending" }
    end

    trait :in_progress do
      status { "in_progress" }
      started_at { Time.current }
    end

    trait :completed do
      status { "completed" }
      started_at { 2.days.ago }
      completed_at { Time.current }
    end

    trait :failed do
      status { "failed" }
      started_at { 2.days.ago }
      completed_at { Time.current }
    end

    trait :high_priority do
      priority { "high" }
    end

    trait :urgent do
      priority { "urgent" }
    end

    trait :overdue do
      due_date { 1.day.ago }
    end

    trait :assigned do
      association :assignee_worker, factory: :worker
    end

    trait :recurring do
      recurrence_rule { "FREQ=DAILY;INTERVAL=1" }
    end
  end
end
