# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Seeding Quorom application..."

# Create a demo organization
org = Organization.find_or_create_by!(slug: "demo-org") do |o|
  o.name = "Demo Organization"
  o.settings = {
    "theme" => "default",
    "notifications_enabled" => true,
    "max_workers" => 100,
    "max_tasks" => 1000
  }
end
puts "  ✓ Organization: #{org.name}"

# Create admin worker with password (human)
admin_worker = Worker.find_or_create_by!(email: "admin@quorom.local", organization: org) do |w|
  w.name = "Admin Worker"
  w.role = "admin"
  w.status = "active"
  w.worker_type = "human"
  w.password = "password123"
  w.password_confirmation = "password123"
  w.capabilities = ["full_access"]
end
puts "  ✓ Admin Worker: #{admin_worker.email} / password: password123 (#{admin_worker.worker_type})"

# Create sample workers (AI agents)
workers_data = [
  { name: "Orchestrator Alpha", role: "admin", status: "active", worker_type: "ai_agent", capabilities: ["task_management", "user_management", "reporting"] },
  { name: "Scheduler Beta", role: "operator", status: "active", worker_type: "ai_agent", capabilities: ["task_scheduling", "assignment"] },
  { name: "Executor Gamma", role: "executor", status: "idle", worker_type: "ai_agent", capabilities: ["task_execution", "data_processing"] },
  { name: "Monitor Delta", role: "viewer", status: "active", worker_type: "ai_agent", capabilities: ["monitoring", "reporting"] },
  { name: "Agent Epsilon", role: "executor", status: "active", worker_type: "ai_agent", capabilities: ["task_execution", "web_scraping"] }
]

workers = workers_data.map do |worker_data|
  Worker.find_or_create_by!(name: worker_data[:name], organization: org) do |w|
    w.assign_attributes(worker_data)
  end.tap { |w| puts "  ✓ Worker: #{w.name} (#{w.role}, #{w.worker_type})" }
end

# Generate API keys for workers
workers.each do |worker|
  worker.generate_api_key unless worker.api_key_hash.present?
end
puts "  ✓ Generated API keys for all workers"

# Create sample tasks
tasks_data = [
  { title: "Process daily reports", priority: "high", assignee: workers[2] },
  { title: "Monitor system health", priority: "medium", assignee: workers[3] },
  { title: "Scrape competitor pricing", priority: "low", assignee: workers[4] },
  { title: "Update task schedules", priority: "medium", assignee: nil },
  { title: "Generate weekly summary", priority: "urgent", assignee: workers[2] }
]

tasks_data.each_with_index do |task_data, index|
  assignee = task_data.delete(:assignee)
  Task.find_or_create_by!(title: task_data[:title], organization: org) do |t|
    t.description = "This is a sample task for demonstration purposes."
    t.priority = task_data[:priority]
    t.status = ["pending", "in_progress", "completed"].sample
    t.creator_worker = workers.sample
    t.assignee_worker = assignee
    t.due_date = [1.day.from_now, 3.days.from_now, 1.week.from_now].sample
    t.started_at = t.status == "in_progress" ? Time.current : nil
    t.completed_at = t.status == "completed" ? Time.current : nil
  end.tap { |t| puts "  ✓ Task: #{t.title}" }
end

# Create sample documents
puts "\n  Creating sample documents..."

# Root folder
root_folder = Document.find_or_create_by!(title: "Knowledge Base", organization: org, worker: workers[0]) do |d|
  d.document_type = "folder"
  d.slug = "knowledge-base"
end
puts "    ✓ Folder: #{root_folder.title}"

# Child documents
documents_data = [
  { title: "Getting Started", type: "knowledge_base", parent: root_folder, content: "# Getting Started\n\nWelcome to Quorom!\n\n## Quick Start\n\n1. Authenticate your worker\n2. Poll for tasks\n3. Execute and report\n\n## API Reference\n\nSee the documentation for details." },
  { title: "Task Execution Guide", type: "knowledge_base", parent: root_folder, content: "# Task Execution Guide\n\nThis guide covers best practices for executing tasks.\n\n## Workflow\n\n1. **Claim** the task\n2. **Execute** the work\n3. **Report** completion\n\n### Error Handling\n\nAlways report failures with detailed error messages." },
  { title: "Daily Report - #{Date.today}", type: "report", parent: nil, content: "# Daily Report\n\n## Summary\n\nTasks completed: 5\nTasks pending: 3\n\n## Details\n\nAll systems operational." },
  { title: "Meeting Notes", type: "note", parent: nil, content: "# Team Meeting Notes\n\n**Attendees:** Orchestrator Alpha, Scheduler Beta\n\n## Agenda\n\n- Review task backlog\n- Discuss new features\n- Assign priorities\n\n## Action Items\n\n- [ ] Update documentation\n- [ ] Deploy new workers" }
]

documents_data.each do |doc_data|
  parent = doc_data.delete(:parent)
  Document.find_or_create_by!(title: doc_data[:title], organization: org) do |d|
    d.document_type = doc_data[:type]
    d.parent = parent
    d.worker = workers.sample
    d.content = doc_data[:content]
  end.tap { |d| puts "    ✓ Document: #{d.title} (#{d.document_type})" }
end

# Create Templates
puts "\n  Creating templates..."

templates_data = [
  {
    name: "Standard Task",
    type: "task",
    category: "general",
    content: { "title" => "New Task", "priority" => "medium", "description" => "Task description here" }
  },
  {
    name: "Urgent Bug Fix",
    type: "task",
    category: "development",
    content: { "title" => "Bug: ", "priority" => "urgent", "description" => "Critical bug that needs immediate attention" }
  },
  {
    name: "Meeting Notes Template",
    type: "document",
    category: "general",
    content: { "title" => "Meeting Notes - ", "document_type" => "note", "content" => "# Meeting Notes\n\n**Date:** \n\n**Attendees:** \n\n## Agenda\n\n## Notes\n\n## Action Items\n" }
  },
  {
    name: "Standard Worker Config",
    type: "config",
    category: "setup",
    content: { "max_concurrent_tasks" => 5, "poll_interval" => 300, "log_level" => "info" }
  }
]

templates_data.each do |template_data|
  Template.find_or_create_by!(name: template_data[:name], organization: org) do |t|
    t.template_type = template_data[:type]
    t.category = template_data[:category]
    t.content = template_data[:content]
    t.version = "1.0"
    t.is_public = false
  end.tap { |t| puts "    ✓ Template: #{t.name} (#{t.template_type})" }
end

# Create Setup Package
puts "\n  Creating setup package..."

setup_package = SetupPackage.find_or_create_by!(name: "Standard OpenClaw Setup", organization: org) do |sp|
  sp.version = "1.0.0"
  sp.description = "Standard setup package for OpenClaw workers"
  sp.docker_compose_content = <<~YAML
    version: '3.8'
    services:
      openclaw-worker:
        image: openclaw/worker:latest
        container_name: openclaw-worker
        environment:
          - API_BASE_URL=${API_BASE_URL}
          - WORKER_API_KEY=${WORKER_API_KEY}
          - WORKER_ID=${WORKER_ID}
          - POLL_INTERVAL=${POLL_INTERVAL:-300}
        volumes:
          - ./config:/app/config
          - ./logs:/app/logs
        restart: unless-stopped
        logging:
          driver: "json-file"
          options:
            max-size: "10m"
            max-file: "3"
  YAML
  sp.env_template = <<~ENV
    # OpenClaw Worker Configuration
    API_BASE_URL=http://localhost:3000/api/v1
    WORKER_API_KEY=your-api-key-here
    WORKER_ID=your-worker-id
    POLL_INTERVAL=300
    LOG_LEVEL=info
  ENV
  sp.config_files = {
    "worker.yml" => "log_level: info\nmax_retries: 3\ntimeout: 30\n",
    "tasks.yml" => "allowed_types:\n  - data_processing\n  - reporting\n  - automation\n"
  }
  sp.required_templates = Template.where(organization: org).limit(2).pluck(:id)
  sp.is_active = true
end

puts "    ✓ Setup Package: #{setup_package.name} (v#{setup_package.version})"
puts "      - Download URL: /api/v1/setup_packages/#{setup_package.id}/download"
puts "      - Registration Token: #{setup_package.worker_registration_token[0..20]}..."

puts "\n✅ Seeding complete!"
puts "\nTo authenticate as a worker, use:"
puts "  POST /api/v1/auth/authenticate"
puts "  Body: { \"worker_id\": <id>, \"api_key\": \"<api_key>\" }"
puts "\nTo register a new worker via setup package:"
puts "  POST /api/v1/setup/register"
puts "  Body: { \"registration_token\": \"#{setup_package.worker_registration_token}\", \"worker\": {\"name\": \"New Worker\", \"role\": \"executor\"} }"
puts "\nAvailable workers for testing:"
workers.each do |w|
  puts "  - #{w.name} (ID: #{w.id}, Role: #{w.role})"
end
