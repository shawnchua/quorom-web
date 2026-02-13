class Template < ApplicationRecord
  belongs_to :organization, optional: true
  belongs_to :parent_template, class_name: "Template", optional: true
  has_many :forks, class_name: "Template", foreign_key: "parent_template_id", dependent: :nullify

  TEMPLATE_TYPES = %w[task document config workflow].freeze

  validates :name, presence: true
  validates :template_type, inclusion: { in: TEMPLATE_TYPES }
  validates :name, uniqueness: { scope: [:organization_id, :template_type] }, if: -> { organization_id.present? }
  validates :name, uniqueness: { scope: :template_type, conditions: -> { where(is_public: true) } }, if: -> { is_public? }

  before_validation :set_defaults, on: :create
  after_initialize :set_defaults, if: :new_record?

  scope :public_templates, -> { where(is_public: true) }
  scope :private_templates, -> { where(is_public: false) }
  scope :by_type, ->(type) { where(template_type: type) }
  scope :by_category, ->(category) { where(category: category) }
  scope :for_organization, ->(org_id) { where(organization_id: [org_id, nil]) }
  scope :popular, -> { order(usage_count: :desc) }
  scope :recent, -> { order(created_at: :desc) }
  scope :by_version, ->(version) { where(version: version) }
  scope :search, ->(query) {
    where("name LIKE ? OR description LIKE ?", "%#{query}%", "%#{query}%")
  }

  def task_template?
    template_type == "task"
  end

  def document_template?
    template_type == "document"
  end

  def config_template?
    template_type == "config"
  end

  def workflow_template?
    template_type == "workflow"
  end

  def public?
    is_public
  end

  def private?
    !is_public
  end

  def forked?
    parent_template_id.present?
  end

  def increment_usage!
    increment!(:usage_count)
  end

  def fork_to_organization(target_organization, new_name: nil)
    return nil if target_organization.nil? || organization_id == target_organization.id

    Template.create!(
      organization: target_organization,
      name: new_name || "#{name} (Fork)",
      description: description,
      template_type: template_type,
      category: category,
      content: content,
      version: "1.0",
      is_public: false,
      parent_template: self
    )
  end

  def apply_to_task(task_attributes = {})
    return nil unless task_template?
    increment_usage!

    task_content = content.is_a?(String) ? JSON.parse(content) : content
    task_attributes.merge(task_content.slice("title", "description", "priority", "metadata"))
  end

  def apply_to_document(document_attributes = {})
    return nil unless document_template?
    increment_usage!

    doc_content = content.is_a?(String) ? JSON.parse(content) : content
    document_attributes.merge(doc_content.slice("title", "content", "document_type", "metadata"))
  end

  def apply_config
    return nil unless config_template?
    increment_usage!

    content.is_a?(String) ? JSON.parse(content) : content
  end

  def content_value(key, default = nil)
    parsed_content = content.is_a?(String) ? JSON.parse(content) : content
    parsed_content&.dig(key.to_s) || default
  rescue JSON::ParserError
    default
  end

  def set_content_value(key, value)
    parsed_content = content.is_a?(String) ? JSON.parse(content) : (content || {})
    parsed_content[key.to_s] = value
    self.content = parsed_content
    save!
  rescue JSON::ParserError
    self.content = { key.to_s => value }
    save!
  end

  def full_name
    forked? ? "#{name} (forked from #{parent_template.name})" : name
  end

  def as_json_for_export
    {
      name: name,
      template_type: template_type,
      category: category,
      content: content,
      version: version,
      exported_at: Time.current.iso8601
    }
  end

  private

  def set_defaults
    self.version ||= "1.0"
    self.usage_count ||= 0
    self.is_public = false if is_public.nil?
    self.category ||= "general"
  end
end
