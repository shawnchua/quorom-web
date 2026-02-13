class Activity < ApplicationRecord
  belongs_to :organization
  belongs_to :worker
  belongs_to :task, optional: true

  validates :action, presence: true
  validates :organization_id, presence: true
  validates :worker_id, presence: true

  scope :recent, -> { order(created_at: :desc) }
  scope :by_worker, ->(worker) { where(worker: worker) }
  scope :by_task, ->(task) { where(task: task) }
  scope :by_action, ->(action) { where(action: action) }
  scope :in_organization, ->(org) { where(organization: org) }
  scope :visible_to, ->(worker) {
    # Workers can see activities within their organization
    where(organization_id: worker.organization_id)
  }
  scope :since, ->(timestamp) { where("created_at > ?", timestamp) }
  scope :within_hours, ->(hours) { where("created_at > ?", hours.hours.ago) }

  def self.visible_actions_for(worker)
    # All actions are visible within the same organization
    # Could be extended to filter sensitive actions
    pluck(:action).uniq
  end

  def display_message
    "#{worker.name} #{action}: #{description}"
  end

  def metadata_value(key, default = nil)
    metadata&.dig(key.to_s) || default
  end
end
