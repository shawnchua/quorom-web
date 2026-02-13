class Api::V1::SetupPackagesController < Api::V1::BaseController
  before_action :set_setup_package, only: [:show, :update, :destroy, :download]
  skip_before_action :authenticate_request, only: [:config, :register]
  skip_before_action :set_current_organization, only: [:config, :register]
  skip_around_action :scope_to_organization, only: [:config, :register]

  # GET /api/v1/setup_packages
  def index
    packages = policy_scope(SetupPackage)
    packages = packages.active if params[:active].present?
    packages = packages.popular if params[:popular].present?
    render_collection packages, SetupPackageSerializer
  end

  # GET /api/v1/setup_packages/:id
  def show
    authorize @setup_package
    render_json @setup_package, SetupPackageSerializer
  end

  # POST /api/v1/setup_packages
  def create
    @setup_package = @current_organization.setup_packages.new(setup_package_params)
    authorize @setup_package

    if @setup_package.save
      render_json @setup_package, SetupPackageSerializer, status: :created
    else
      render_errors @setup_package
    end
  end

  # PATCH/PUT /api/v1/setup_packages/:id
  def update
    authorize @setup_package

    if @setup_package.update(setup_package_params)
      render_json @setup_package, SetupPackageSerializer
    else
      render_errors @setup_package
    end
  end

  # DELETE /api/v1/setup_packages/:id
  def destroy
    authorize @setup_package
    @setup_package.destroy
    head :no_content
  end

  # GET /api/v1/setup_packages/:id/download
  def download
    authorize @setup_package

    bundle = @setup_package.download_bundle

    render json: {
      docker_compose: bundle[:docker_compose],
      env_template: bundle[:env_template],
      config_files: bundle[:config_files],
      setup_script: bundle[:setup_script],
      worker_registration_token: bundle[:worker_registration_token],
      package_info: bundle[:package_info]
    }
  end

  # GET /api/v1/setup/config
  # Public endpoint for initial setup discovery
  def config
    # Return basic configuration for setup
    render json: {
      api_version: "v1",
      endpoints: {
        base: api_v1_url,
        auth: api_v1_auth_authenticate_url,
        poll: api_v1_poll_updates_url,
        register: api_v1_setup_register_url
      },
      features: {
        polling: true,
        websockets: false,
        auto_registration: true
      }
    }
  end

  # POST /api/v1/setup/register
  # Public endpoint for worker registration
  def register
    token = params[:registration_token]
    package = SetupPackage.find_by(worker_registration_token: token)

    if package.nil? || !package.active?
      return render json: { error: "Invalid or inactive setup package" }, status: :unauthorized
    end

    worker_params = params.require(:worker).permit(
      :name,
      :description,
      :role,
      capabilities: [],
      configuration: {}
    )

    result = package.create_worker_from_registration(worker_params, remote_ip: request.remote_ip)

    if result[:errors]
      render json: { errors: result[:errors] }, status: :unprocessable_entity
    else
      worker = result[:worker]
      api_key = result[:api_key]

      # Generate JWT token for immediate use
      jwt_token = JwtService.encode(
        worker_id: worker.id,
        organization_id: worker.organization_id,
        role: worker.role
      )

      render json: {
        message: "Worker registered successfully",
        worker: {
          id: worker.id,
          name: worker.name,
          role: worker.role,
          organization_id: worker.organization_id
        },
        api_key: api_key,
        token: jwt_token,
        expires_at: JwtService.expiration_time,
        endpoints: {
          api_base: api_v1_url,
          poll: api_v1_poll_updates_url,
          tasks: api_v1_tasks_url
        }
      }
    end
  end

  private

  def set_setup_package
    @setup_package = SetupPackage.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Setup package not found" }, status: :not_found
  end

  def setup_package_params
    params.require(:setup_package).permit(
      :name,
      :version,
      :description,
      :docker_compose_content,
      :env_template,
      :setup_script,
      :is_active,
      config_files: {},
      required_templates: []
    )
  end
end
