class Worker < ApplicationRecord
  belongs_to :organization
  belongs_to :setup_package, optional: true
  has_many :created_tasks, class_name: "Task", foreign_key: "creator_worker_id", dependent: :nullify
  has_many :assigned_tasks, class_name: "Task", foreign_key: "assignee_worker_id", dependent: :nullify
  has_many :activities, dependent: :destroy
  has_many :documents, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :conversation_participants, dependent: :destroy
  has_many :conversations, through: :conversation_participants
  has_many :messages, dependent: :destroy

  ROLES = %w[admin operator executor viewer].freeze
  STATUSES = %w[active idle error offline].freeze

  validates :name, presence: true
  validates :role, inclusion: { in: ROLES }
  validates :status, inclusion: { in: STATUSES }
  validates :api_key_hash, uniqueness: true, allow_nil: true

  before_validation :set_default_status, on: :create

  scope :active, -> { where(status: "active") }
  scope :by_role, ->(role) { where(role: role) }
  scope :visible_to, ->(worker) {
    # Workers can see other workers in same organization
    where(organization_id: worker.organization_id).where.not(id: worker.id)
  }

  def admin?
    role == "admin"
  end

  def operator?
    role == "operator"
  end

  def executor?
    role == "executor"
  end

  def viewer?
    role == "viewer"
  end

  def can_assign_tasks?
    admin? || operator?
  end

  def can_assign_to?(target_worker)
    return false unless can_assign_tasks?
    return true if admin?
    # Operators can assign to executors and viewers
    target_worker.executor? || target_worker.viewer?
  end

  def can_see_all_tasks?
    admin? || operator?
  end

  def can_update_task?(task)
    return true if admin?
    return true if operator? && task.assignee_worker_id != id
    task.assignee_worker_id == id
  end

  def generate_api_key
    api_key = SecureRandom.base64(32)
    self.api_key_hash = BCrypt::Password.create(api_key)
    self.api_key_last_rotated_at = Time.current
    save!
    api_key # Return the plain key once
  end

  def verify_api_key(key)
    return false if api_key_hash.nil?
    BCrypt::Password.new(api_key_hash) == key
  end

  def clear_api_key
    update!(api_key_hash: nil, api_key_last_rotated_at: nil)
  end

  def capability?(cap)
    current_capabilities = capabilities.is_a?(String) ? JSON.parse(capabilities) : capabilities
    current_capabilities&.include?(cap.to_s)
  rescue JSON::ParserError
    false
  end

  def add_capability(cap)
    current_capabilities = capabilities.is_a?(String) ? JSON.parse(capabilities) : (capabilities || [])
    current_capabilities = Array(current_capabilities)
    unless current_capabilities.include?(cap.to_s)
      current_capabilities << cap.to_s
      self.capabilities = current_capabilities
      save!
    end
  rescue JSON::ParserError
    self.capabilities = [cap.to_s]
    save!
  end

  def remove_capability(cap)
    current_capabilities = capabilities.is_a?(String) ? JSON.parse(capabilities) : (capabilities || [])
    current_capabilities = Array(current_capabilities)
    self.capabilities = current_capabilities.reject { |c| c == cap.to_s }
    save!
  rescue JSON::ParserError
    self.capabilities = []
    save!
  end

  def configuration_value(key, default = nil)
    configuration&.dig(key.to_s) || default
  end

  def set_configuration(key, value)
    self.configuration = (configuration || {}).merge(key.to_s => value)
    save!
  end

  def log_activity(action, description: nil, task: nil, metadata: {})
    activities.create!(
      action: action,
      description: description,
      task: task,
      metadata: metadata,
      organization: organization
    )
  end

  # Get all conversations for this worker, ordered by most recent activity
  def conversations
    Conversation.for_worker(self).recent
  end

  # Get or create a direct conversation with another worker
  def direct_conversation_with(other_worker)
    return nil unless other_worker.organization_id == organization_id

    Conversation.joins(:conversation_participants)
                .where(organization_id: organization_id)
                .where(conversation_participants: { worker_id: [id, other_worker.id] })
                .group("conversations.id")
                .having("COUNT(DISTINCT conversation_participants.worker_id) = 2")
                .first
  end

  private

  def set_default_status
    self.status ||= "idle"
  end
end
