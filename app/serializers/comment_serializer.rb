class CommentSerializer
  include JSONAPI::Serializer

  attributes :content, :created_at, :updated_at

  attribute :worker do |comment|
    {
      id: comment.worker_id,
      name: comment.worker.name
    }
  end

  attribute :task do |comment|
    {
      id: comment.task_id,
      title: comment.task.title
    }
  end

  attribute :organization do |comment|
    {
      id: comment.organization_id,
      name: comment.organization.name
    }
  end
end
