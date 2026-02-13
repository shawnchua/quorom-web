class Api::V1::VisibilityController < Api::V1::BaseController
  # GET /api/v1/visibility/workers
  def workers
    require_worker!

    workers = Worker.visible_to(current_worker)
    workers = workers.active if params[:active].present?
    workers = workers.by_role(params[:role]) if params[:role].present?

    # Include current workload info
    workers_with_stats = workers.map do |worker|
      {
        id: worker.id,
        name: worker.name,
        role: worker.role,
        status: worker.status,
        current_tasks_count: worker.assigned_tasks.where(status: %w[pending in_progress]).count,
        completed_tasks_today: worker.assigned_tasks
          .where(status: "completed")
          .where("completed_at >= ?", 24.hours.ago)
          .count,
        last_activity_at: worker.activities.maximum(:created_at)
      }
    end

    render json: { data: workers_with_stats }
  end

  # GET /api/v1/visibility/activities
  def activities
    require_worker!

    activities = Activity.visible_to(current_worker).recent

    # Filter by specific worker
    activities = activities.by_worker(Worker.find(params[:worker_id])) if params[:worker_id].present?

    # Filter by action type
    activities = activities.by_action(params[:action]) if params[:action].present?

    # Time range filtering
    activities = activities.since(params[:since]) if params[:since].present?
    activities = activities.within_hours(params[:hours].to_i) if params[:hours].present?

    # Pagination
    page = params[:page]&.to_i || 1
    per_page = [(params[:per_page]&.to_i || 20), 100].min

    paginated = activities.page(page).per(per_page)

    render_collection paginated, ActivitySerializer,
      meta: pagination_meta(paginated)
  end
end
