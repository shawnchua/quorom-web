FactoryBot.define do
  factory :template do
    name { Faker::Lorem.words(number: 3).join(" ").titleize }
    description { Faker::Lorem.sentence }
    template_type { %w[task document config workflow].sample }
    category { %w[general onboarding reporting automation].sample }
    content { { "key" => "value", "title" => name, "description" => description } }
    version { "1.0" }
    is_public { false }
    usage_count { 0 }
    association :organization

    trait :public do
      is_public { true }
      organization { nil }
    end

    trait :private do
      is_public { false }
    end

    trait :task_template do
      template_type { "task" }
      content { { "title" => "New Task", "priority" => "medium", "description" => "Task description" } }
    end

    trait :document_template do
      template_type { "document" }
      content { { "title" => "New Document", "content" => "# Document\n\nContent here", "document_type" => "note" } }
    end

    trait :config_template do
      template_type { "config" }
      content { { "setting1" => "value1", "setting2" => "value2" } }
    end

    trait :workflow_template do
      template_type { "workflow" }
      content { { "steps" => ["step1", "step2", "step3"] } }
    end

    trait :forked do
      association :parent_template, factory: :template
    end

    trait :with_high_usage do
      usage_count { 100 }
    end
  end
end
