class ActivitySerializer
  include JSONAPI::Serializer

  attributes :action, :description, :metadata, :created_at

  attribute :worker do |activity|
    {
      id: activity.worker_id,
      name: activity.worker.name
    }
  end

  attribute :task do |activity|
    if activity.task
      {
        id: activity.task.id,
        title: activity.task.title
      }
    end
  end

  attribute :display_message do |activity|
    activity.display_message
  end
end
