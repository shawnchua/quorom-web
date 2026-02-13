class Admin::AuthController < ApplicationController
  skip_before_action :authenticate_request, only: [:sign_in, :auth0_callback, :auth0_failure]

  # POST /admin/auth/sign_in
  def sign_in
    user = User.find_by(email: sign_in_params[:email])

    if user&.valid_password?(sign_in_params[:password])
      # Update Devise tracking
      user.update_tracked_fields!(request)

      render json: {
        user: {
          id: user.id,
          email: user.email,
          role: user.role,
          organization_id: user.organization_id
        },
        token: generate_user_token(user)
      }
    else
      render json: { error: "Invalid email or password" }, status: :unauthorized
    end
  end

  # GET/POST /admin/auth/auth0 (OAuth callback)
  def auth0_callback
    auth = request.env["omniauth.auth"]

    if auth.nil?
      return render json: { error: "OAuth authentication failed" }, status: :unauthorized
    end

    user = User.from_auth0(auth)

    if user.nil?
      # Create new user from Auth0 data
      # Note: In production, you'd want additional validation/organization selection
      organization = Organization.find_or_create_by(name: "Default Org") do |org|
        org.slug = "default-org"
      end

      user = User.create!(
        email: auth.info.email,
        auth0_uid: auth.uid,
        auth_provider: "auth0",
        organization: organization,
        password: Devise.friendly_token[0, 20],
        confirmed_at: Time.current
      )
    end

    render json: {
      user: {
        id: user.id,
        email: user.email,
        role: user.role,
        organization_id: user.organization_id
      },
      token: generate_user_token(user)
    }
  end

  # GET /admin/auth/failure
  def auth0_failure
    render json: {
      error: "OAuth authentication failed",
      message: params[:message]
    }, status: :unauthorized
  end

  # DELETE /admin/auth/sign_out
  def sign_out
    # For stateless API, sign out is handled client-side
    # Just confirm the action
    render json: { message: "Signed out successfully" }
  end

  private

  def sign_in_params
    params.require(:user).permit(:email, :password)
  end

  def generate_user_token(user)
    JwtService.encode(
      user_id: user.id,
      organization_id: user.organization_id,
      role: user.role,
      type: "user"
    )
  end
end
