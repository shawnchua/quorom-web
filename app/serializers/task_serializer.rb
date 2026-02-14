class TaskSerializer
  include JSONAPI::Serializer

  attributes :title, :description, :status, :priority, :due_date, :metadata, :recurrence_rule, :created_at, :updated_at

  attribute :started_at
  attribute :completed_at

  attribute :organization do |task|
    {
      id: task.organization_id,
      name: task.organization.name
    }
  end

  attribute :creator_worker do |task|
    if task.creator_worker
      {
        id: task.creator_worker.id,
        name: task.creator_worker.name
      }
    end
  end

  attribute :assignee_worker do |task|
    if task.assignee_worker
      {
        id: task.assignee_worker.id,
        name: task.assignee_worker.name
      }
    end
  end

  attribute :duration do |task|
    task.duration
  end

  attribute :overdue do |task|
    task.overdue?
  end

  attribute :due_soon do |task|
    task.due_soon?
  end

  attribute :comments_count do |task|
    task.comments.count
  end
end
