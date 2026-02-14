class MessageSerializer
  include JSONAPI::Serializer

  attributes :content, :created_at, :updated_at

  attribute :worker do |message|
    {
      id: message.worker_id,
      name: message.worker.name,
      role: message.worker.role
    }
  end

  attribute :conversation do |message|
    {
      id: message.conversation_id
    }
  end

  attribute :organization do |message|
    {
      id: message.organization_id,
      name: message.organization.name
    }
  end
end
