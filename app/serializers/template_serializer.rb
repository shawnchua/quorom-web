class TemplateSerializer
  include JSONAPI::Serializer

  attributes :name, :description, :template_type, :category, :content, :version, :is_public, :usage_count, :created_at, :updated_at

  attribute :organization do |template|
    if template.organization
      {
        id: template.organization_id,
        name: template.organization.name
      }
    end
  end

  attribute :parent_template do |template|
    if template.parent_template
      {
        id: template.parent_template_id,
        name: template.parent_template.name
      }
    end
  end

  attribute :forks_count do |template|
    template.forks.count
  end

  attribute :is_forked do |template|
    template.forked?
  end

  attribute :full_name do |template|
    template.full_name
  end

  attribute :content_preview do |template|
    content = template.content.is_a?(String) ? JSON.parse(template.content) : template.content
    content.to_s.truncate(200)
  rescue
    ""
  end
end
