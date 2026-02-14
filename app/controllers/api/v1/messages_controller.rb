class Api::V1::MessagesController < Api::V1::BaseController
  before_action :set_conversation

  # GET /api/v1/conversations/:conversation_id/messages
  def index
    authorize_conversation!

    messages = @conversation.messages.visible_to(current_worker).recent

    # Mark conversation as read
    @conversation.mark_as_read_for(current_worker)

    # Pagination
    if params[:page].present?
      messages = messages.page(params[:page]).per(params[:per_page] || 50)
      meta = pagination_meta(messages)
      render_collection messages, MessageSerializer, meta: meta
    else
      render_collection messages, MessageSerializer
    end
  end

  # POST /api/v1/conversations/:conversation_id/messages
  def create
    authorize_conversation!

    @message = @conversation.messages.new(message_params)
    @message.worker = current_worker
    @message.organization = current_worker.organization

    if @message.save
      render_json @message, MessageSerializer, status: :created
    else
      render_errors @message
    end
  end

  private

  def set_conversation
    @conversation = Conversation.find(params[:conversation_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Conversation not found" }, status: :not_found
  end

  def authorize_conversation!
    unless @conversation.workers.exists?(id: current_worker.id)
      render json: { error: "You are not a participant in this conversation" }, status: :forbidden
    end
  end

  def message_params
    params.require(:message).permit(:content)
  end
end
