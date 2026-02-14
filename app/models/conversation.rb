class Conversation < ApplicationRecord
  belongs_to :organization
  has_many :messages, dependent: :destroy
  has_many :conversation_participants, dependent: :destroy
  has_many :workers, through: :conversation_participants

  validates :organization_id, presence: true

  scope :in_organization, ->(org) { where(organization: org) }
  scope :for_worker, ->(worker) {
    joins(:conversation_participants)
      .where(conversation_participants: { worker_id: worker.id })
      .distinct
  }
  scope :recent, -> { order(updated_at: :desc) }

  def unread_count_for(worker)
    participant = conversation_participants.find_by(worker: worker)
    return 0 unless participant

    messages.where("created_at > ?", participant.last_read_at || participant.created_at).count
  end

  def last_message
    messages.order(created_at: :desc).first
  end

  def mark_as_read_for(worker)
    participant = conversation_participants.find_by(worker: worker)
    return unless participant

    participant.update!(last_read_at: Time.current)
  end

  def participant_names
    workers.pluck(:name).join(", ")
  end

  def other_participant(worker)
    workers.where.not(id: worker.id).first
  end
end
