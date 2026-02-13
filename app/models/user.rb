class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable, :trackable, :omniauthable, omniauth_providers: [:auth0]

  belongs_to :organization

  ROLES = %w[super_admin org_admin].freeze
  AUTH_PROVIDERS = %w[devise auth0].freeze

  validates :email, presence: true, uniqueness: { case_insensitive: true }
  validates :role, inclusion: { in: ROLES }
  validates :auth_provider, inclusion: { in: AUTH_PROVIDERS }

  before_validation :set_default_role, on: :create

  scope :super_admins, -> { where(role: "super_admin") }
  scope :org_admins, -> { where(role: "org_admin") }

  def super_admin?
    role == "super_admin"
  end

  def org_admin?
    role == "org_admin"
  end

  def self.from_auth0(auth)
    user = find_by(auth0_uid: auth.uid)

    if user.nil?
      # Create new user - requires organization context
      # This should be handled by the controller with additional org info
      nil
    else
      user.update(
        email: auth.info.email,
        last_sign_in_at: user.current_sign_in_at,
        current_sign_in_at: Time.current
      )
      user
    end
  end

  def display_name
    email.split("@").first
  end

  private

  def set_default_role
    self.role ||= "org_admin"
    self.auth_provider ||= "devise"
  end
end
