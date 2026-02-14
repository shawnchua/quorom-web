class ConversationSerializer
  include JSONAPI::Serializer

  attributes :created_at, :updated_at

  attribute :organization do |conversation|
    {
      id: conversation.organization_id,
      name: conversation.organization.name
    }
  end

  attribute :participants do |conversation|
    conversation.workers.map do |worker|
      {
        id: worker.id,
        name: worker.name,
        role: worker.role
      }
    end
  end

  attribute :last_message do |conversation|
    if conversation.last_message
      {
        id: conversation.last_message.id,
        content: conversation.last_message.content.truncate(200),
        worker_name: conversation.last_message.worker.name,
        created_at: conversation.last_message.created_at
      }
    end
  end

  attribute :unread_count do |conversation, params|
    if params && params[:current_worker]
      conversation.unread_count_for(params[:current_worker])
    else
      0
    end
  end
end
