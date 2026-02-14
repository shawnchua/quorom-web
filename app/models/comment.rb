class Comment < ApplicationRecord
  belongs_to :organization
  belongs_to :task
  belongs_to :worker

  validates :content, presence: true
  validates :organization_id, presence: true
  validates :task_id, presence: true
  validates :worker_id, presence: true

  scope :recent, -> { order(created_at: :desc) }
  scope :in_organization, ->(org) { where(organization: org) }
  scope :for_task, ->(task) { where(task: task) }
  scope :visible_to, ->(worker) {
    where(organization_id: worker.organization_id)
  }

  after_create :log_comment_created

  private

  def log_comment_created
    worker.log_activity(
      "comment_added",
      description: "Commented on task: #{task.title}",
      task: task,
      metadata: { comment_id: id, comment_preview: content.truncate(100) }
    )
  end
end
