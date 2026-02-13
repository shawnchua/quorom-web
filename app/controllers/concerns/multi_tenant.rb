module MultiTenant
  extend ActiveSupport::Concern

  included do
    before_action :set_current_organization
    around_action :scope_to_organization
  end

  private

  def set_current_organization
    @current_organization ||= current_user&.organization || current_worker&.organization

    if @current_organization.nil?
      render json: { error: "No organization context" }, status: :unprocessable_entity
    end
  end

  def scope_to_organization
    Current.organization = @current_organization
    yield
  ensure
    Current.organization = nil
  end

  def require_organization_context
    render json: { error: "Organization context required" }, status: :unprocessable_entity unless @current_organization
  end
end
