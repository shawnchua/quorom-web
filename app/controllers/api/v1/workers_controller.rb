class Api::V1::WorkersController < Api::V1::BaseController
  before_action :set_worker, only: [:show, :update, :destroy, :generate_api_key, :activities, :details]
  before_action :require_admin!, only: [:create, :destroy, :generate_api_key]

  # GET /api/v1/workers
  def index
    workers = policy_scope(Worker)
    workers = workers.by_role(params[:role]) if params[:role].present?
    workers = workers.where(status: params[:status]) if params[:status].present?
    workers = workers.active if params[:active].present?

    render_collection workers, WorkerSerializer
  end

  # GET /api/v1/workers/:id
  def show
    authorize @worker
    render_json @worker, WorkerSerializer
  end

  # POST /api/v1/workers
  def create
    @worker = @current_organization.workers.new(worker_params)
    authorize @worker

    if @worker.save
      @worker.log_activity("worker_created", description: "Worker #{@worker.name} created")
      render_json @worker, WorkerSerializer, status: :created
    else
      render_errors @worker
    end
  end

  # PATCH/PUT /api/v1/workers/:id
  def update
    authorize @worker

    if @worker.update(worker_params)
      @worker.log_activity("worker_updated", description: "Worker #{@worker.name} updated")
      render_json @worker, WorkerSerializer
    else
      render_errors @worker
    end
  end

  # DELETE /api/v1/workers/:id
  def destroy
    authorize @worker
    @worker.log_activity("worker_deleted", description: "Worker #{@worker.name} deleted")
    @worker.destroy
    head :no_content
  end

  # POST /api/v1/workers/:id/generate_api_key
  def generate_api_key
    authorize @worker, :generate_api_key?

    api_key = @worker.generate_api_key
    @worker.log_activity("api_key_generated", description: "API key regenerated")

    render json: {
      api_key: api_key,
      worker_id: @worker.id,
      generated_at: @worker.api_key_last_rotated_at
    }
  end

  # GET /api/v1/workers/:id/activities
  def activities
    authorize @worker, :activities?

    activities = @worker.activities.recent
    activities = activities.since(params[:since]) if params[:since].present?
    activities = activities.within_hours(params[:hours].to_i) if params[:hours].present?

    render_collection activities, ActivitySerializer
  end

  # GET /api/v1/workers/:id/details
  def details
    authorize @worker, :show?
    render_json @worker, WorkerDetailSerializer
  end

  # PATCH /api/v1/workers/me/password
  def change_password
    if current_worker.change_password(
      params[:current_password],
      params[:new_password],
      params[:new_password_confirmation]
    )
      current_worker.log_activity("password_changed", description: "Password updated successfully")
      render json: { message: "Password updated successfully" }, status: :ok
    else
      render json: { errors: current_worker.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def set_worker
    @worker = Worker.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Worker not found" }, status: :not_found
  end

  def worker_params
    params.require(:worker).permit(
      :name,
      :description,
      :role,
      :status,
      :configuration,
      capabilities: []
    )
  end
end
