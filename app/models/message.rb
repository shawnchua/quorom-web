class Message < ApplicationRecord
  belongs_to :organization
  belongs_to :conversation
  belongs_to :worker

  validates :content, presence: true
  validates :organization_id, presence: true
  validates :conversation_id, presence: true
  validates :worker_id, presence: true

  scope :recent, -> { order(created_at: :desc) }
  scope :in_organization, ->(org) { where(organization: org) }
  scope :for_conversation, ->(conversation) { where(conversation: conversation) }
  scope :visible_to, ->(worker) {
    where(organization_id: worker.organization_id)
  }

  after_create :update_conversation_timestamp
  after_create :log_message_sent

  private

  def update_conversation_timestamp
    conversation.touch
  end

  def log_message_sent
    worker.log_activity(
      "message_sent",
      description: "Sent message in conversation with #{conversation.participant_names}",
      metadata: {
        message_id: id,
        conversation_id: conversation_id,
        message_preview: content.truncate(100)
      }
    )
  end
end
