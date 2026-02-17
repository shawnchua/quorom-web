class WorkerDetailSerializer
  include JSONAPI::Serializer

  # Worker profile attributes
  attributes :id, :name, :email, :role, :status, :worker_type, :created_at

  attribute :last_active_at do |worker|
    worker.activities.recent.first&.created_at || worker.updated_at
  end

  attribute :organization do |worker|
    {
      id: worker.organization.id,
      name: worker.organization.name
    }
  end

  # Task statistics
  attribute :tasks do |worker|
    task_counts = worker.assigned_tasks.group(:status).count
    {
      pending: task_counts['pending'] || 0,
      in_progress: task_counts['in_progress'] || 0,
      completed: task_counts['completed'] || 0,
      failed: task_counts['failed'] || 0,
      recent_pending: worker.assigned_tasks.pending.includes(:creator_worker, :organization).limit(5).map do |task|
        {
          id: task.id,
          title: task.title,
          priority: task.priority,
          created_at: task.created_at,
          due_date: task.due_date
        }
      end,
      recent_in_progress: worker.assigned_tasks.in_progress.includes(:creator_worker, :organization).limit(5).map do |task|
        {
          id: task.id,
          title: task.title,
          priority: task.priority,
          started_at: task.started_at,
          due_date: task.due_date
        }
      end,
      recent_completed: worker.assigned_tasks.completed.order(completed_at: :desc).includes(:creator_worker, :organization).limit(5).map do |task|
        {
          id: task.id,
          title: task.title,
          completed_at: task.completed_at,
          completion_time_seconds: task.started_at && task.completed_at ? (task.completed_at - task.started_at).to_i : nil
        }
      end
    }
  end

  # Recent activities
  attribute :activities do |worker|
    recent_activities = worker.activities.recent.limit(20).includes(:task, :organization)
    {
      recent: recent_activities.map do |activity|
        {
          id: activity.id,
          action: activity.action,
          description: activity.description,
          created_at: activity.created_at,
          task_id: activity.task_id,
          task_title: activity.task&.title
        }
      end,
      total_this_week: worker.activities.where('created_at > ?', 7.days.ago).count
    }
  end

  # Current task (if any)
  attribute :current_task do |worker|
    current = worker.assigned_tasks.in_progress.order(started_at: :desc).first
    if current
      {
        id: current.id,
        title: current.title,
        priority: current.priority,
        started_at: current.started_at,
        due_date: current.due_date
      }
    end
  end

  # Performance metrics
  attribute :performance do |worker|
    completed_count = worker.assigned_tasks.completed.count
    
    # Average completion time for tasks completed in the last 30 days
    recent_completed_tasks = worker.assigned_tasks
                                   .completed
                                   .where('completed_at > ?', 30.days.ago)
                                   .where.not(started_at: nil)
    
    avg_completion_time = if recent_completed_tasks.any?
      total_time = recent_completed_tasks.sum { |t| t.completed_at - t.started_at }
      (total_time / recent_completed_tasks.count).to_i
    else
      0
    end

    {
      tasks_completed_count: completed_count,
      average_completion_time_seconds: avg_completion_time,
      recent_activity_timeline: worker.activities.recent.limit(10).map do |activity|
        {
          date: activity.created_at.to_date,
          action: activity.action,
          description: activity.description
        }
      end
    }
  end
end