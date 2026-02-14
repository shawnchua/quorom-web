module Authenticable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_request
    attr_reader :current_worker, :current_user
  end

  private

  def authenticate_request
    # Try worker JWT authentication first
    if authenticate_worker
      return
    end

    # Then try user (admin) authentication
    if authenticate_user
      return
    end

    render json: { error: "Unauthorized" }, status: :unauthorized
  end

  def authenticate_worker
    header = request.headers["Authorization"]
    return false if header.nil?

    token = header.split(" ").last
    decoded = JwtService.decode(token)
    return false if decoded.nil?

    @current_worker = Worker.find_by(id: decoded[:worker_id])
    return false if @current_worker.nil? || @current_worker.status == "offline"

    @current_organization = @current_worker.organization
    true
  rescue ActiveRecord::RecordNotFound
    false
  end

  def authenticate_user
    # For Devise token-based auth or session
    # Only available if Devise helpers are included
    return false unless respond_to?(:user_signed_in?, true) && user_signed_in?

    @current_user = current_user
    @current_organization = @current_user.organization
    true
  end

  def require_worker!
    render json: { error: "Worker access required" }, status: :forbidden unless @current_worker
  end

  def require_user!
    render json: { error: "User access required" }, status: :forbidden unless @current_user
  end

  def require_admin!
    return render json: { error: "Forbidden" }, status: :forbidden unless @current_worker&.admin?
  end

  def require_operator_or_admin!
    return render json: { error: "Forbidden" }, status: :forbidden unless @current_worker&.can_assign_tasks?
  end
end
