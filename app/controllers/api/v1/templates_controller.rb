class Api::V1::TemplatesController < Api::V1::BaseController
  before_action :set_template, only: [:show, :update, :destroy, :fork]
  skip_before_action :authenticate_request, only: [:public_templates]

  # GET /api/v1/templates
  def index
    templates = policy_scope(Template)

    # Filter by type
    templates = templates.by_type(params[:type]) if params[:type].present?

    # Filter by category
    templates = templates.by_category(params[:category]) if params[:category].present?

    # Search
    templates = templates.search(params[:q]) if params[:q].present?

    # Sorting
    templates = case params[:sort]
                when "popular"
                  templates.popular
                when "recent"
                  templates.recent
                else
                  templates.recent
                end

    render_collection templates, TemplateSerializer
  end

  # GET /api/v1/templates/public
  def public_templates
    templates = Template.public_templates

    # Filter by type
    templates = templates.by_type(params[:type]) if params[:type].present?

    # Filter by category
    templates = templates.by_category(params[:category]) if params[:category].present?

    render_collection templates, TemplateSerializer
  end

  # GET /api/v1/templates/:id
  def show
    authorize @template
    render_json @template, TemplateSerializer
  end

  # POST /api/v1/templates
  def create
    @template = Template.new(template_params)
    @template.organization = @current_organization if @current_organization
    @template.is_public = false unless user&.super_admin?

    authorize @template

    if @template.save
      render_json @template, TemplateSerializer, status: :created
    else
      render_errors @template
    end
  end

  # PATCH/PUT /api/v1/templates/:id
  def update
    authorize @template

    if @template.update(template_params)
      render_json @template, TemplateSerializer
    else
      render_errors @template
    end
  end

  # DELETE /api/v1/templates/:id
  def destroy
    authorize @template
    @template.destroy
    head :no_content
  end

  # POST /api/v1/templates/:id/fork
  def fork
    authorize @template, :fork?

    return render json: { error: "Template already belongs to your organization" }, status: :unprocessable_entity if @template.organization_id == @current_organization&.id

    forked_template = @template.fork_to_organization(@current_organization, new_name: params[:new_name])

    if forked_template
      render_json forked_template, TemplateSerializer, status: :created
    else
      render json: { error: "Failed to fork template" }, status: :unprocessable_entity
    end
  end

  private

  def set_template
    @template = Template.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Template not found" }, status: :not_found
  end

  def template_params
    params.require(:template).permit(
      :name,
      :description,
      :template_type,
      :category,
      :content,
      :version,
      :is_public
    )
  end
end
