class Document < ApplicationRecord
  belongs_to :organization
  belongs_to :worker
  belongs_to :parent, class_name: "Document", optional: true
  has_many :children, class_name: "Document", foreign_key: "parent_id", dependent: :nullify

  DOCUMENT_TYPES = %w[note report knowledge_base task_attachment folder].freeze

  validates :title, presence: true
  validates :slug, presence: true, uniqueness: { scope: :organization_id }
  validates :document_type, inclusion: { in: DOCUMENT_TYPES }
  validates :slug, format: { with: /\A[a-z0-9-]+\z/, message: "only allows lowercase letters, numbers, and hyphens" }

  before_validation :generate_slug, on: :create
  after_save :write_to_file, if: :saved_change_to_content?
  after_destroy :delete_file

  scope :by_type, ->(type) { where(document_type: type) }
  scope :root_documents, -> { where(parent_id: nil) }
  scope :notes, -> { where(document_type: "note") }
  scope :reports, -> { where(document_type: "report") }
  scope :knowledge_base, -> { where(document_type: "knowledge_base") }
  scope :task_attachments, -> { where(document_type: "task_attachment") }
  scope :folders, -> { where(document_type: "folder") }
  scope :visible_to, ->(worker) { where(organization_id: worker.organization_id) }
  scope :by_worker, ->(worker) { where(worker_id: worker.id) }
  scope :search, ->(query) {
    where("title LIKE ? OR content LIKE ?", "%#{query}%", "%#{query}%")
  }
  scope :recent, -> { order(updated_at: :desc) }
  scope :alphabetical, -> { order(:title) }
  scope :in_folder, ->(parent_id) { where(parent_id: parent_id) }
  scope :updated_since, ->(timestamp) { where("updated_at > ?", timestamp) }

  def folder?
    document_type == "folder"
  end

  def note?
    document_type == "note"
  end

  def report?
    document_type == "report"
  end

  def knowledge_base?
    document_type == "knowledge_base"
  end

  def task_attachment?
    document_type == "task_attachment"
  end

  def path
    return file_path if file_path.present?
    generate_file_path
  end

  def storage_directory
    Rails.root.join("storage", "documents", organization_id.to_s, worker_id.to_s)
  end

  def full_storage_path
    Rails.root.join("storage", "documents", organization_id.to_s, worker_id.to_s, filename)
  end

  def filename
    "#{slug}.md"
  end

  def render_markdown
    return "" if content.blank?

    # Simple markdown to HTML rendering
    # In production, use a proper markdown library like Redcarpet or CommonMarker
    html = content.dup

    # Headers
    html.gsub!(/^### (.+)$/, '<h3>\1</h3>')
    html.gsub!(/^## (.+)$/, '<h2>\1</h2>')
    html.gsub!(/^# (.+)$/, '<h1>\1</h1>')

    # Bold and italic
    html.gsub!(/\*\*\*(.+?)\*\*\*/, '<strong><em>\1</em></strong>')
    html.gsub!(/\*\*(.+?)\*\*/, '<strong>\1</strong>')
    html.gsub!(/\*(.+?)\*/, '<em>\1</em>')
    html.gsub!(/__(.+?)__/, '<strong>\1</strong>')
    html.gsub!(/_(.+?)_/, '<em>\1</em>')

    # Code blocks
    html.gsub!(/```(.+?)```/m, '<pre><code>\1</code></pre>')
    html.gsub!(/`(.+?)`/, '<code>\1</code>')

    # Links
    html.gsub!(/\[([^\]]+)\]\(([^)]+)\)/, '<a href="\2">\1</a>')

    # Lists
    html.gsub!(/^\s*-\s+(.+)$/, '<li>\1</li>')
    html.gsub!(/(<li>.+<\/li>\n?)+/, '<ul>\0</ul>')
    html.gsub!(/^\s*\d+\.\s+(.+)$/, '<li>\1</li>')
    html.gsub!(/(<li>.+<\/li>\n?)+/, '<ol>\0</ol>')

    # Line breaks
    html.gsub!(/\n\n/, "</p><p>")
    html.gsub!(/\n/, "<br>")

    # Wrap in paragraphs if not already wrapped
    html = "<p>#{html}</p>" unless html.start_with?("<")

    html
  end

  def word_count
    return 0 if content.blank?
    content.split(/\s+/).count
  end

  def reading_time
    # Average reading speed: 200 words per minute
    (word_count / 200.0).ceil
  end

  def metadata_value(key, default = nil)
    metadata&.dig(key.to_s) || default
  end

  def set_metadata(key, value)
    self.metadata = (metadata || {}).merge(key.to_s => value)
    save!
  end

  def breadcrumb
    crumbs = []
    current = self
    while current
      crumbs.unshift(current)
      current = current.parent
    end
    crumbs
  end

  def ancestors
    breadcrumb[0..-2]
  end

  def descendants
    result = []
    children.each do |child|
      result << child
      result.concat(child.descendants)
    end
    result
  end

  def siblings
    parent ? parent.children.where.not(id: id) : Document.none
  end

  def move_to(new_parent)
    return false if new_parent == self
    return false if new_parent&.ancestors&.include?(self) # Prevent circular reference

    update!(parent: new_parent)
  end

  def duplicate(new_title: nil, new_worker: nil)
    Document.create!(
      organization: organization,
      worker: new_worker || worker,
      title: new_title || "#{title} (Copy)",
      document_type: document_type,
      parent: parent,
      content: content,
      metadata: metadata
    )
  end

  def export_to_file
    write_to_file
    full_storage_path.to_s
  end

  def read_from_file
    return nil unless File.exist?(full_storage_path)

    File.read(full_storage_path)
  end

  def file_exists?
    File.exist?(full_storage_path)
  end

  def file_size
    return 0 unless file_exists?
    File.size(full_storage_path)
  end

  def last_modified
    return nil unless file_exists?
    File.mtime(full_storage_path)
  end

  def sync_from_file
    return false unless file_exists?

    file_content = read_from_file
    return false if file_content == content

    update!(content: file_content)
  end

  private

  def generate_slug
    return if slug.present?
    base = title.to_s.downcase.gsub(/[^a-z0-9]+/, "-")
    base = base.gsub(/^-+|-+$/, "")
    base = "untitled" if base.blank?

    # Make unique within organization
    unique_slug = base
    counter = 1
    while Document.exists?(organization_id: organization_id, slug: unique_slug)
      unique_slug = "#{base}-#{counter}"
      counter += 1
    end

    self.slug = unique_slug
  end

  def generate_file_path
    "storage/documents/#{organization_id}/#{worker_id}/#{filename}"
  end

  def write_to_file
    return if folder?

    FileUtils.mkdir_p(storage_directory)
    File.write(full_storage_path, content.to_s)
    update_column(:file_path, generate_file_path) unless file_path.present?
  end

  def delete_file
    return if folder?
    return unless File.exist?(full_storage_path)

    File.delete(full_storage_path)
  end
end
