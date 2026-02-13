class Api::V1::OrganizationsController < Api::V1::BaseController
  before_action :set_organization, only: [:show, :update, :destroy]
  skip_before_action :authenticate_request, only: [:create]
  skip_before_action :set_current_organization, only: [:create, :index]
  skip_around_action :scope_to_organization, only: [:create]

  # GET /api/v1/organizations
  def index
    organizations = policy_scope(Organization)
    render_collection organizations, OrganizationSerializer
  end

  # GET /api/v1/organizations/:id
  def show
    authorize @organization
    render_json @organization, OrganizationSerializer
  end

  # POST /api/v1/organizations
  def create
    @organization = Organization.new(organization_params)
    authorize @organization

    if @organization.save
      render_json @organization, OrganizationSerializer, status: :created
    else
      render_errors @organization
    end
  end

  # PATCH/PUT /api/v1/organizations/:id
  def update
    authorize @organization

    if @organization.update(organization_params)
      render_json @organization, OrganizationSerializer
    else
      render_errors @organization
    end
  end

  # DELETE /api/v1/organizations/:id
  def destroy
    authorize @organization
    @organization.destroy
    head :no_content
  end

  private

  def set_organization
    @organization = Organization.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Organization not found" }, status: :not_found
  end

  def organization_params
    params.require(:organization).permit(:name, :slug, settings: {})
  end
end
