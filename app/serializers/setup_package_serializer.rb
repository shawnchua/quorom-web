class SetupPackageSerializer
  include JSONAPI::Serializer

  attributes :name, :version, :description, :config_files, :required_templates, :is_active, :download_count, :created_at, :updated_at

  attribute :organization do |package|
    {
      id: package.organization_id,
      name: package.organization.name
    }
  end

  attribute :docker_compose_preview do |package|
    package.docker_compose_content.to_s.truncate(500) if package.docker_compose_content.present?
  end

  attribute :env_template_preview do |package|
    package.env_template.to_s.truncate(300) if package.env_template.present?
  end

  attribute :setup_script_preview do |package|
    package.setup_script.to_s.truncate(300) if package.setup_script.present?
  end

  attribute :has_registration_token do |package|
    package.worker_registration_token.present?
  end

  attribute :estimated_setup_time do |package|
    package.estimated_setup_time
  end

  attribute :registered_workers_count do |package|
    package.registered_workers.count
  end

  attribute :required_templates_list do |package|
    package.required_templates_list.map do |template|
      {
        id: template.id,
        name: template.name,
        template_type: template.template_type
      }
    end
  end

  attribute :download_url do |package|
    "/api/v1/setup_packages/#{package.id}/download"
  end

  attribute :status do |package|
    {
      active: package.active?,
      compose_valid: package.compose_file_valid?,
      has_script: package.setup_script.present?
    }
  end
end
