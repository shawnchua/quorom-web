class ApplicationController < ActionController::API
  include ActionController::MimeResponds
  include Pundit::Authorization
  include Authenticable
  include MultiTenant

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from ActionController::ParameterMissing, with: :parameter_missing

  # Pundit uses this to determine the user context for policies
  def pundit_user
    current_worker || current_user
  end

  private

  def user_not_authorized
    render json: { error: "You are not authorized to perform this action" }, status: :forbidden
  end

  def record_not_found(exception)
    render json: { error: "Record not found", message: exception.message }, status: :not_found
  end

  def parameter_missing(exception)
    render json: { error: "Missing parameter", message: exception.message }, status: :unprocessable_entity
  end

  def pagination_meta(object)
    {
      current_page: object.current_page,
      next_page: object.next_page,
      prev_page: object.prev_page,
      total_pages: object.total_pages,
      total_count: object.total_count
    }
  end
end
