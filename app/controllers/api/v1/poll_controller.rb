class Api::V1::PollController < Api::V1::BaseController
  # GET /api/v1/poll/updates
  # Polling endpoint for workers to get updates since last poll
  def updates
    require_worker!

    # Default to 5 minutes ago if no timestamp provided
    since = params[:since] ? Time.parse(params[:since]) : 5.minutes.ago

    response = {
      timestamp: Time.current.iso8601,
      since: since.iso8601,
      data: {}
    }

    # Include tasks updated since last poll
    if params[:include_tasks] != "false"
      tasks = Task.visible_to(current_worker).updated_since(since)
      response[:data][:tasks] = serialize_collection(tasks, TaskSerializer)
    end

    # Include activities since last poll
    if params[:include_activities] != "false"
      activities = Activity.visible_to(current_worker).since(since)
      response[:data][:activities] = serialize_collection(activities, ActivitySerializer)
    end

    # Include worker status changes
    if params[:include_workers] != "false"
      workers = Worker.visible_to(current_worker)
                        .where("updated_at > ?", since)
      response[:data][:workers] = serialize_collection(workers, WorkerSerializer)
    end

    # Include document updates
    if params[:include_documents] != "false"
      documents = Document.visible_to(current_worker).updated_since(since)
      response[:data][:documents] = serialize_collection(documents, DocumentSerializer)
    end

    # Include my assigned tasks count by status
    response[:data][:my_tasks_summary] = {
      pending: current_worker.assigned_tasks.pending.count,
      in_progress: current_worker.assigned_tasks.in_progress.count,
      overdue: current_worker.assigned_tasks.overdue.count,
      due_soon: current_worker.assigned_tasks.due_soon.count
    }

    # Include document summary
    response[:data][:my_documents_summary] = {
      total: current_worker.documents.count,
      recent: current_worker.documents.updated_since(24.hours.ago).count
    }

    # Notifications for the current worker
    response[:data][:notifications] = generate_notifications(since)

    render json: response
  rescue ArgumentError => e
    render json: { error: "Invalid timestamp format" }, status: :bad_request
  end

  # GET /api/v1/poll/documents
  # Polling endpoint specifically for document changes
  def documents
    require_worker!

    since = params[:since] ? Time.parse(params[:since]) : 5.minutes.ago

    documents = Document.visible_to(current_worker).updated_since(since)

    # Filter by type
    documents = documents.by_type(params[:type]) if params[:type].present?

    # Filter by parent
    documents = documents.in_folder(params[:parent_id]) if params[:parent_id].present?

    # Filter by worker
    documents = documents.by_worker(Worker.find(params[:worker_id])) if params[:worker_id].present?

    render json: {
      timestamp: Time.current.iso8601,
      since: since.iso8601,
      count: documents.count,
      documents: serialize_collection(documents, DocumentSerializer)
    }
  rescue ArgumentError => e
    render json: { error: "Invalid timestamp format" }, status: :bad_request
  end

  private

  def generate_notifications(since)
    notifications = []

    # New tasks assigned to this worker
    new_tasks = current_worker.assigned_tasks
                  .where("created_at > ?", since)
                  .where.not(creator_worker_id: current_worker.id)

    new_tasks.each do |task|
      notifications << {
        type: "new_task",
        message: "New task assigned: #{task.title}",
        task_id: task.id,
        priority: task.priority,
        created_at: task.created_at
      }
    end

    # Tasks that became overdue
    overdue_tasks = current_worker.assigned_tasks
                      .where("due_date BETWEEN ? AND ?", since - 5.minutes, Time.current)
                      .overdue

    overdue_tasks.each do |task|
      notifications << {
        type: "task_overdue",
        message: "Task overdue: #{task.title}",
        task_id: task.id,
        due_date: task.due_date,
        created_at: Time.current
      }
    end

    notifications.sort_by { |n| n[:created_at] }.reverse
  end
end
