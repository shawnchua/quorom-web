class Task < ApplicationRecord
  belongs_to :organization
  belongs_to :creator_worker, class_name: "Worker", optional: true
  belongs_to :assignee_worker, class_name: "Worker", optional: true
  has_many :activities, dependent: :nullify
  has_many :comments, dependent: :destroy

  STATUSES = %w[pending in_progress completed failed].freeze
  PRIORITIES = %w[low medium high urgent].freeze

  validates :title, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :priority, inclusion: { in: PRIORITIES }
  validates :organization_id, presence: true

  before_validation :set_default_status, on: :create
  before_validation :set_default_priority, on: :create

  after_create :log_creation
  after_update :log_status_change, if: :saved_change_to_status?

  scope :pending, -> { where(status: "pending") }
  scope :in_progress, -> { where(status: "in_progress") }
  scope :completed, -> { where(status: "completed") }
  scope :failed, -> { where(status: "failed") }
  scope :by_priority, ->(priority) { where(priority: priority) }
  scope :overdue, -> { where("due_date < ? AND status NOT IN (?)", Time.current, %w[completed failed]) }
  scope :due_soon, ->(hours = 24) { where("due_date BETWEEN ? AND ?", Time.current, Time.current + hours.hours) }
  scope :assigned_to, ->(worker) { where(assignee_worker: worker) }
  scope :created_by, ->(worker) { where(creator_worker: worker) }
  scope :visible_to, ->(worker) {
    if worker.can_see_all_tasks?
      where(organization_id: worker.organization_id)
    else
      where(assignee_worker_id: worker.id)
    end
  }
  scope :updated_since, ->(timestamp) { where("updated_at > ?", timestamp) }

  def pending?
    status == "pending"
  end

  def in_progress?
    status == "in_progress"
  end

  def completed?
    status == "completed"
  end

  def failed?
    status == "failed"
  end

  def assign_to(worker, assigned_by: nil)
    old_assignee = assignee_worker
    update!(assignee_worker: worker)
    log_assignment(old_assignee, assigned_by)
  end

  def start!(started_by: nil)
    return false unless pending?
    update!(status: "in_progress", started_at: Time.current)
    log_status_change(started_by)
  end

  def complete!(completed_by: nil)
    return false unless in_progress?
    update!(status: "completed", completed_at: Time.current)
    log_status_change(completed_by)
  end

  def fail!(reason: nil, failed_by: nil)
    update!(status: "failed", completed_at: Time.current)
    log_failure(reason, failed_by)
  end

  def overdue?
    return false if due_date.nil? || completed? || failed?
    due_date < Time.current
  end

  def due_soon?(hours = 24)
    return false if due_date.nil? || completed? || failed?
    due_date.between?(Time.current, Time.current + hours.hours)
  end

  def duration
    return nil if started_at.nil? || completed_at.nil?
    completed_at - started_at
  end

  def metadata_value(key, default = nil)
    metadata&.dig(key.to_s) || default
  end

  def set_metadata(key, value)
    self.metadata = (metadata || {}).merge(key.to_s => value)
    save!
  end

  private

  def set_default_status
    self.status ||= "pending"
  end

  def set_default_priority
    self.priority ||= "medium"
  end

  def log_creation
    creator_worker&.log_activity(
      "task_created",
      description: "Created task: #{title}",
      task: self,
      metadata: { priority: priority }
    )
  end

  def log_status_change(triggered_by = nil)
    actor = triggered_by || assignee_worker || creator_worker
    actor&.log_activity(
      "task_#{status}",
      description: "Task '#{title}' changed to #{status}",
      task: self,
      metadata: { previous_status: status_before_last_save }
    )
  end

  def log_assignment(old_assignee, assigned_by)
    actor = assigned_by || creator_worker
    actor&.log_activity(
      "task_assigned",
      description: "Task '#{title}' assigned to #{assignee_worker&.name}",
      task: self,
      metadata: {
        previous_assignee_id: old_assignee&.id,
        new_assignee_id: assignee_worker&.id
      }
    )
  end

  def log_failure(reason, failed_by)
    actor = failed_by || assignee_worker || creator_worker
    actor&.log_activity(
      "task_failed",
      description: "Task '#{title}' failed: #{reason}",
      task: self,
      metadata: { failure_reason: reason }
    )
  end
end
