class Api::V1::AuthController < Api::V1::BaseController
  skip_before_action :authenticate_request, only: [:authenticate, :refresh, :login]
  skip_before_action :set_current_organization, only: [:authenticate, :refresh, :login]

  # POST /api/v1/auth/login (email/password authentication - humans only)
  def login
    worker = Worker.find_by(email: params[:email])

    if worker.nil?
      return render json: { error: "Invalid email or password" }, status: :unauthorized
    end
    
    # Check if worker is AI agent trying to use password auth
    if worker.ai_agent?
      return render json: { error: "AI agents must use API key authentication" }, status: :forbidden
    end

    if !worker.valid_password?(params[:password])
      return render json: { error: "Invalid email or password" }, status: :unauthorized
    end

    # Update worker status
    worker.update!(status: "active") unless worker.status == "active"

    # Generate JWT token
    token = JwtService.encode(
      worker_id: worker.id,
      organization_id: worker.organization_id,
      role: worker.role
    )

    refresh_token = JwtService.encode(
      { worker_id: worker.id, type: "refresh" },
      7.days.from_now
    )

    render json: {
      token: token,
      refresh_token: refresh_token,
      expires_at: JwtService.expiration_time,
      worker: {
        id: worker.id,
        name: worker.name,
        role: worker.role,
        email: worker.email,
        organization_id: worker.organization_id,
        worker_type: worker.worker_type
      }
    }
  end

  # POST /api/v1/auth/authenticate (API key authentication)
  def authenticate
    worker = Worker.find_by(id: params[:worker_id])

    if worker.nil?
      return render json: { error: "Invalid credentials" }, status: :unauthorized
    end

    unless worker.verify_api_key(params[:api_key])
      return render json: { error: "Invalid credentials" }, status: :unauthorized
    end

    # Update worker status
    worker.update!(status: "active") unless worker.status == "active"

    # Generate JWT token
    token = JwtService.encode(
      worker_id: worker.id,
      organization_id: worker.organization_id,
      role: worker.role
    )

    refresh_token = JwtService.encode(
      { worker_id: worker.id, type: "refresh" },
      7.days.from_now
    )

    render json: {
      token: token,
      refresh_token: refresh_token,
      expires_at: JwtService.expiration_time,
      worker: {
        id: worker.id,
        name: worker.name,
        role: worker.role,
        organization_id: worker.organization_id,
        worker_type: worker.worker_type
      }
    }
  end

  # POST /api/v1/auth/refresh
  def refresh
    refresh_token = params[:refresh_token]
    decoded = JwtService.decode(refresh_token)

    if decoded.nil? || decoded[:type] != "refresh"
      return render json: { error: "Invalid refresh token" }, status: :unauthorized
    end

    worker = Worker.find_by(id: decoded[:worker_id])

    if worker.nil?
      return render json: { error: "Worker not found" }, status: :unauthorized
    end

    # Generate new access token
    token = JwtService.encode(
      worker_id: worker.id,
      organization_id: worker.organization_id,
      role: worker.role
    )

    render json: {
      token: token,
      expires_at: JwtService.expiration_time
    }
  end

  # POST /api/v1/auth/sign_out
  def sign_out
    # Set worker to idle status
    current_worker&.update!(status: "idle")

    render json: { message: "Signed out successfully" }
  end
end
