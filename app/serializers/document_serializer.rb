class DocumentSerializer
  include JSONAPI::Serializer

  attributes :title, :slug, :document_type, :content, :metadata, :file_path, :created_at, :updated_at

  attribute :organization do |document|
    {
      id: document.organization_id,
      name: document.organization.name
    }
  end

  attribute :worker do |document|
    {
      id: document.worker_id,
      name: document.worker.name
    }
  end

  attribute :parent do |document|
    if document.parent
      {
        id: document.parent_id,
        title: document.parent.title,
        slug: document.parent.slug
      }
    end
  end

  attribute :children do |document|
    document.children.map do |child|
      {
        id: child.id,
        title: child.title,
        slug: child.slug,
        document_type: child.document_type
      }
    end
  end

  attribute :rendered_content do |document|
    document.render_markdown
  end

  attribute :word_count do |document|
    document.word_count
  end

  attribute :reading_time do |document|
    document.reading_time
  end

  attribute :breadcrumb do |document|
    document.breadcrumb.map do |doc|
      {
        id: doc.id,
        title: doc.title,
        slug: doc.slug
      }
    end
  end

  attribute :file_info do |document|
    {
      exists: document.file_exists?,
      size: document.file_size,
      last_modified: document.last_modified,
      full_path: document.full_storage_path.to_s
    }
  end
end
