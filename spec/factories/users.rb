FactoryBot.define do
  factory :user do
    email { Faker::Internet.unique.email }
    password { "password123" }
    password_confirmation { "password123" }
    role { "org_admin" }
    auth_provider { "devise" }
    confirmed_at { Time.current }
    association :organization

    trait :super_admin do
      role { "super_admin" }
    end

    trait :org_admin do
      role { "org_admin" }
    end

    trait :auth0 do
      auth_provider { "auth0" }
      auth0_uid { "auth0|#{SecureRandom.hex(12)}" }
    end

    trait :unconfirmed do
      confirmed_at { nil }
    end
  end
end
