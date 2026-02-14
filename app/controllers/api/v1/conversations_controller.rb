class Api::V1::ConversationsController < Api::V1::BaseController
  before_action :set_conversation, only: [:show]

  # GET /api/v1/conversations
  def index
    conversations = Conversation.for_worker(current_worker)
                                .in_organization(current_worker.organization)
                                .recent

    # Pagination
    if params[:page].present?
      conversations = conversations.page(params[:page]).per(params[:per_page] || 20)
      meta = pagination_meta(conversations)
      render_collection conversations, ConversationSerializer, options: { params: { current_worker: current_worker } }, meta: meta
    else
      render_collection conversations, ConversationSerializer, options: { params: { current_worker: current_worker } }
    end
  end

  # GET /api/v1/conversations/:id
  def show
    authorize_conversation!
    @conversation.mark_as_read_for(current_worker)
    render_json @conversation, ConversationSerializer, options: { params: { current_worker: current_worker } }
  end

  # POST /api/v1/conversations
  def create
    # Validate participants
    participant_ids = params[:participant_ids] || []
    participant_ids << params[:participant_id] if params[:participant_id].present?
    participant_ids = participant_ids.uniq

    if participant_ids.empty?
      return render json: { error: "At least one participant is required" }, status: :unprocessable_entity
    end

    # Verify all participants are in the same organization
    participants = Worker.where(id: participant_ids, organization_id: current_worker.organization_id)

    if participants.count != participant_ids.count
      return render json: { error: "One or more participants not found in your organization" }, status: :unprocessable_entity
    end

    # Include current worker in participants
    all_participants = (participants + [current_worker]).uniq

    # Check for existing direct conversation between same participants (only for 1:1 conversations)
    if all_participants.count == 2
      other_worker = all_participants.find { |w| w.id != current_worker.id }
      existing = find_existing_direct_conversation(current_worker, other_worker)
      if existing
        return render_json existing, ConversationSerializer, options: { params: { current_worker: current_worker } }
      end
    end

    # Create conversation
    conversation = nil
    ActiveRecord::Base.transaction do
      conversation = current_worker.organization.conversations.create!

      all_participants.each do |worker|
        conversation.conversation_participants.create!(worker: worker)
      end
    end

    render_json conversation, ConversationSerializer, status: :created, options: { params: { current_worker: current_worker } }
  end

  private

  def set_conversation
    @conversation = Conversation.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Conversation not found" }, status: :not_found
  end

  def authorize_conversation!
    unless @conversation.workers.exists?(id: current_worker.id)
      render json: { error: "You are not a participant in this conversation" }, status: :forbidden
    end
  end

  def find_existing_direct_conversation(worker1, worker2)
    Conversation.joins(:conversation_participants)
                .where(organization_id: worker1.organization_id)
                .where(conversation_participants: { worker_id: [worker1.id, worker2.id] })
                .group("conversations.id")
                .having("COUNT(DISTINCT conversation_participants.worker_id) = 2")
                .first
  end
end
