class Api::V1::DocumentsController < Api::V1::BaseController
  before_action :set_document, only: [:show, :update, :destroy, :raw, :export]

  # GET /api/v1/documents
  def index
    documents = policy_scope(Document)

    # Filter by type
    documents = documents.by_type(params[:type]) if params[:type].present?

    # Filter by parent (folder)
    if params[:parent_id].present?
      documents = documents.in_folder(params[:parent_id])
    elsif params[:root_only].present?
      documents = documents.root_documents
    end

    # Filter by worker
    documents = documents.by_worker(Worker.find(params[:worker_id])) if params[:worker_id].present?

    # Search
    documents = documents.search(params[:q]) if params[:q].present?

    # Sorting
    documents = case params[:sort]
                when "title"
                  documents.alphabetical
                when "updated"
                  documents.recent
                else
                  documents.recent
                end

    render_collection documents, DocumentSerializer
  end

  # GET /api/v1/documents/:id
  def show
    authorize @document
    render_json @document, DocumentSerializer
  end

  # GET /api/v1/documents/:id/raw
  def raw
    authorize @document
    render plain: @document.content.to_s, content_type: "text/markdown"
  end

  # GET /api/v1/documents/:id/export
  def export
    authorize @document

    file_path = @document.export_to_file

    if File.exist?(file_path)
      send_file file_path,
                filename: @document.filename,
                type: "text/markdown",
                disposition: "attachment"
    else
      render json: { error: "File not found" }, status: :not_found
    end
  end

  # POST /api/v1/documents
  def create
    @document = @current_organization.documents.new(document_params)
    @document.worker = current_worker if current_worker

    authorize @document

    if @document.save
      render_json @document, DocumentSerializer, status: :created
    else
      render_errors @document
    end
  end

  # PATCH/PUT /api/v1/documents/:id
  def update
    authorize @document

    if @document.update(document_params)
      render_json @document, DocumentSerializer
    else
      render_errors @document
    end
  end

  # DELETE /api/v1/documents/:id
  def destroy
    authorize @document
    @document.destroy
    head :no_content
  end

  private

  def set_document
    @document = Document.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Document not found" }, status: :not_found
  end

  def document_params
    params.require(:document).permit(
      :title,
      :slug,
      :document_type,
      :parent_id,
      :content,
      metadata: {}
    )
  end
end
