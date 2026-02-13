class OrganizationSerializer
  include JSONAPI::Serializer

  attributes :name, :slug, :settings, :created_at, :updated_at
end
