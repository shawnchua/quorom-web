class WorkerSerializer
  include JSONAPI::Serializer

  attributes :name, :description, :role, :status, :capabilities, :configuration, :created_at, :updated_at

  attribute :api_key_info do |worker|
    {
      last_rotated_at: worker.api_key_last_rotated_at,
      has_key: worker.api_key_hash.present?
    }
  end

  attribute :organization do |worker|
    {
      id: worker.organization_id,
      name: worker.organization.name
    }
  end

  attribute :current_tasks_count do |worker|
    worker.assigned_tasks.where(status: %w[pending in_progress]).count
  end

  attribute :completed_tasks_count do |worker|
    worker.assigned_tasks.where(status: "completed").count
  end
end
