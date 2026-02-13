FactoryBot.define do
  factory :document do
    title { Faker::Lorem.sentence }
    slug { title.parameterize }
    document_type { "note" }
    content { Faker::Markdown.random }
    metadata { { "tags" => ["test"], "category" => "general" } }
    association :organization
    association :worker

    trait :note do
      document_type { "note" }
    end

    trait :report do
      document_type { "report" }
    end

    trait :knowledge_base do
      document_type { "knowledge_base" }
    end

    trait :task_attachment do
      document_type { "task_attachment" }
    end

    trait :folder do
      document_type { "folder" }
      content { nil }
    end

    trait :with_parent do
      association :parent, factory: :document, document_type: "folder"
    end

    trait :with_children do
      after(:create) do |document|
        create_list(:document, 3, parent: document, organization: document.organization, worker: document.worker)
      end
    end

    trait :with_file do
      after(:create) do |document|
        document.export_to_file
      end
    end
  end
end
