class Api::V1::TasksController < Api::V1::BaseController
  before_action :set_task, only: [:show, :update, :destroy, :assign, :start, :complete, :fail]

  # GET /api/v1/tasks
  def index
    tasks = policy_scope(Task)

    # Filter by status
    tasks = tasks.where(status: params[:status]) if params[:status].present?

    # Filter by priority
    tasks = tasks.by_priority(params[:priority]) if params[:priority].present?

    # Filter by assignee
    tasks = tasks.assigned_to(Worker.find(params[:assignee_id])) if params[:assignee_id].present?

    # Filter overdue
    tasks = tasks.overdue if params[:overdue].present?

    # Filter due soon
    tasks = tasks.due_soon(params[:due_hours].to_i) if params[:due_hours].present?

    # Search by title
    tasks = tasks.where("title LIKE ?", "%#{params[:q]}%") if params[:q].present?

    render_collection tasks, TaskSerializer
  end

  # GET /api/v1/tasks/:id
  def show
    authorize @task
    render_json @task, TaskSerializer
  end

  # POST /api/v1/tasks
  def create
    @task = @current_organization.tasks.new(task_params)
    @task.creator_worker = current_worker if current_worker

    authorize @task

    if @task.save
      render_json @task, TaskSerializer, status: :created
    else
      render_errors @task
    end
  end

  # PATCH/PUT /api/v1/tasks/:id
  def update
    authorize @task

    if @task.update(task_params)
      render_json @task, TaskSerializer
    else
      render_errors @task
    end
  end

  # DELETE /api/v1/tasks/:id
  def destroy
    authorize @task
    @task.destroy
    head :no_content
  end

  # POST /api/v1/tasks/:id/assign
  def assign
    authorize @task, :assign?

    target_worker = Worker.find(params[:worker_id])

    unless current_worker.can_assign_to?(target_worker)
      return render json: { error: "Cannot assign to this worker" }, status: :forbidden
    end

    @task.assign_to(target_worker, assigned_by: current_worker)
    render_json @task, TaskSerializer
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Target worker not found" }, status: :not_found
  end

  # POST /api/v1/tasks/:id/start
  def start
    authorize @task

    if @task.start!(started_by: current_worker)
      render_json @task, TaskSerializer
    else
      render json: { error: "Task cannot be started" }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/tasks/:id/complete
  def complete
    authorize @task

    if @task.complete!(completed_by: current_worker)
      render_json @task, TaskSerializer
    else
      render json: { error: "Task cannot be completed" }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/tasks/:id/fail
  def fail
    authorize @task

    @task.fail!(reason: params[:reason], failed_by: current_worker)
    render_json @task, TaskSerializer
  end

  private

  def set_task
    @task = Task.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Task not found" }, status: :not_found
  end

  def task_params
    params.require(:task).permit(
      :title,
      :description,
      :status,
      :priority,
      :due_date,
      :recurrence_rule,
      :assignee_worker_id,
      metadata: {}
    )
  end
end
