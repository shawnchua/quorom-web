class ConversationParticipant < ApplicationRecord
  belongs_to :conversation
  belongs_to :worker

  validates :conversation_id, presence: true
  validates :worker_id, presence: true
  validates :worker_id, uniqueness: { scope: :conversation_id }

  before_create :set_last_read_at

  scope :for_worker, ->(worker) { where(worker: worker) }
  scope :for_conversation, ->(conversation) { where(conversation: conversation) }

  private

  def set_last_read_at
    self.last_read_at ||= Time.current
  end
end
