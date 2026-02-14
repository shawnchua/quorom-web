class Api::V1::CommentsController < Api::V1::BaseController
  before_action :set_task
  before_action :set_comment, only: [:update, :destroy]

  # GET /api/v1/tasks/:task_id/comments
  def index
    comments = @task.comments.visible_to(current_worker).recent

    # Pagination
    if params[:page].present?
      comments = comments.page(params[:page]).per(params[:per_page] || 20)
      meta = pagination_meta(comments)
      render_collection comments, CommentSerializer, meta: meta
    else
      render_collection comments, CommentSerializer
    end
  end

  # POST /api/v1/tasks/:task_id/comments
  def create
    @comment = @task.comments.new(comment_params)
    @comment.worker = current_worker
    @comment.organization = current_worker.organization

    authorize @task, :show?

    if @comment.save
      render_json @comment, CommentSerializer, status: :created
    else
      render_errors @comment
    end
  end

  # PATCH/PUT /api/v1/tasks/:task_id/comments/:id
  def update
    authorize @comment.task, :show?

    # Only comment author can update
    unless @comment.worker_id == current_worker.id || current_worker.admin?
      return render json: { error: "Can only update your own comments" }, status: :forbidden
    end

    if @comment.update(comment_params)
      render_json @comment, CommentSerializer
    else
      render_errors @comment
    end
  end

  # DELETE /api/v1/tasks/:task_id/comments/:id
  def destroy
    authorize @comment.task, :show?

    # Only comment author or admin can delete
    unless @comment.worker_id == current_worker.id || current_worker.admin?
      return render json: { error: "Can only delete your own comments" }, status: :forbidden
    end

    @comment.destroy
    head :no_content
  end

  private

  def set_task
    @task = Task.find(params[:task_id])
    authorize @task, :show?
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Task not found" }, status: :not_found
  end

  def set_comment
    @comment = @task.comments.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Comment not found" }, status: :not_found
  end

  def comment_params
    params.require(:comment).permit(:content)
  end
end
