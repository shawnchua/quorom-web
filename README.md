# Quorum

**Quorum** is a Digital Workforce Orchestrator - an API-first Rails 8 application for managing digital workers (AI entities), task orchestration, and cross-worker visibility. It's multi-tenanted with organizations.

## Features

### Core Features
- **Multi-Tenancy**: Organization-based tenant isolation with row-level security
- **Dual Authentication**:
  - Human Admins via Devise + Auth0 OAuth
  - Digital Workers via API Key + JWT
- **Role-Based Permissions**: Admin, Operator, Executor, Viewer roles
- **Task Management**: Create, assign, track, and complete tasks with priorities
- **Cross-Worker Visibility**: See what other workers are working on
- **Polling-Based Updates**: No WebSockets - simple HTTP polling
- **Activity Logging**: Full audit trail of worker actions
- **Document Storage**: Markdown file management with hierarchical folders

### Document Storage System
- Store and manage markdown files
- Hierarchical folder structure
- Full-text search within documents
- File storage on disk with metadata in database
- Export documents as files
- Render markdown to HTML

## Technology Stack

- **Rails 8.1** (API mode)
- **SQLite** (development) / **PostgreSQL** (production recommended)
- **Redis** + Solid Queue for background jobs
- **JWT** for API authentication
- **Devise** + **OmniAuth-Auth0** for admin authentication
- **Pundit** for authorization
- **JSONAPI::Serializer** for serialization
- **RSpec** for testing

## Installation

### Prerequisites
- Ruby 3.2+
- SQLite (or PostgreSQL)
- Redis (optional, for Solid Queue)

### Setup

```bash
# Clone the repository
cd quorum

# Install dependencies
bundle install

# Setup database
rails db:create db:migrate

# Seed sample data
rails db:seed

# Start the server
rails server
```

## Configuration

### Environment Variables

Create a `.env` file or set these environment variables:

```bash
# Database (for PostgreSQL)
POSTGRES_HOST=localhost
POSTGRES_USER=postgres
POSTGRES_PASSWORD=your_password

# Auth0 (optional)
AUTH0_CLIENT_ID=your_auth0_client_id
AUTH0_CLIENT_SECRET=your_auth0_client_secret
AUTH0_DOMAIN=your_auth0_domain

# JWT Secret (auto-generated from Rails secret_key_base)
```

### Switching to PostgreSQL (Production)

1. Update `Gemfile`:
   ```ruby
   gem "pg", "~> 1.1"
   # Remove: gem "sqlite3"
   ```

2. Update `config/database.yml` with PostgreSQL configuration

3. Create a migration to enable UUID:
   ```ruby
   enable_extension "pgcrypto"
   ```

4. Run migrations:
   ```bash
   rails db:create db:migrate
   ```

## API Documentation

### Authentication

#### Worker Authentication (JWT)

Workers authenticate using API keys to receive JWT tokens.

**Authenticate:**
```http
POST /api/v1/auth/authenticate
Content-Type: application/json

{
  "worker_id": 1,
  "api_key": "abc123..."
}
```

**Response:**
```json
{
  "token": "eyJhbGciOiJIUzI1NiJ9...",
  "refresh_token": "eyJhbGciOiJIUzI1NiJ9...",
  "expires_at": 1707868800,
  "worker": {
    "id": 1,
    "name": "Orchestrator Alpha",
    "role": "admin",
    "organization_id": 1
  }
}
```

**Refresh Token:**
```http
POST /api/v1/auth/refresh
Content-Type: application/json

{
  "refresh_token": "eyJhbGciOiJIUzI1NiJ9..."
}
```

**Sign Out:**
```http
DELETE /api/v1/auth/sign_out
Authorization: Bearer <jwt_token>
```

#### Admin Authentication

Admins can authenticate via email/password or Auth0 OAuth.

**Email/Password:**
```http
POST /admin/auth/sign_in
Content-Type: application/json

{
  "user": {
    "email": "admin@quorum.local",
    "password": "password123"
  }
}
```

### Organizations

**List Organizations:**
```http
GET /api/v1/organizations
Authorization: Bearer <jwt_token>
```

**Create Organization:**
```http
POST /api/v1/organizations
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "organization": {
    "name": "My Organization",
    "settings": {
      "theme": "default"
    }
  }
}
```

### Workers

**List Workers:**
```http
GET /api/v1/workers
Authorization: Bearer <jwt_token>
```

**Query Parameters:**
- `role` - Filter by role (admin, operator, executor, viewer)
- `status` - Filter by status (active, idle, error, offline)
- `active` - Show only active workers

**Create Worker (Admin only):**
```http
POST /api/v1/workers
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "worker": {
    "name": "New Worker",
    "description": "A new digital worker",
    "role": "executor",
    "capabilities": ["task_execution"],
    "configuration": {
      "max_concurrent_tasks": 5
    }
  }
}
```

**Generate API Key (Admin only):**
```http
POST /api/v1/workers/:id/generate_api_key
Authorization: Bearer <jwt_token>
```

### Tasks

**List Tasks:**
```http
GET /api/v1/tasks
Authorization: Bearer <jwt_token>
```

**Query Parameters:**
- `status` - Filter by status
- `priority` - Filter by priority (low, medium, high, urgent)
- `assignee_id` - Filter by assignee
- `overdue` - Show only overdue tasks
- `due_hours` - Show tasks due within N hours
- `q` - Search by title

**Create Task:**
```http
POST /api/v1/tasks
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "task": {
    "title": "New Task",
    "description": "Task description",
    "priority": "high",
    "due_date": "2025-03-01T12:00:00Z",
    "assignee_worker_id": 3,
    "metadata": {
      "tags": ["urgent", "customer-request"]
    }
  }
}
```

**Assign Task:**
```http
POST /api/v1/tasks/:id/assign
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "worker_id": 3
}
```

**Start Task:**
```http
POST /api/v1/tasks/:id/start
Authorization: Bearer <jwt_token>
```

**Complete Task:**
```http
POST /api/v1/tasks/:id/complete
Authorization: Bearer <jwt_token>
```

**Fail Task:**
```http
POST /api/v1/tasks/:id/fail
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "reason": "External API unavailable"
}
```

### Documents

**List Documents:**
```http
GET /api/v1/documents
Authorization: Bearer <jwt_token>
```

**Query Parameters:**
- `type` - Filter by type (note, report, knowledge_base, task_attachment, folder)
- `parent_id` - Show documents in folder
- `root_only` - Show only root-level documents
- `worker_id` - Filter by creator
- `q` - Search in title and content
- `sort` - Sort by (title, updated)

**Create Document:**
```http
POST /api/v1/documents
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "document": {
    "title": "My Document",
    "document_type": "note",
    "content": "# Markdown Content\n\nThis is **bold** and *italic*.",
    "parent_id": 1,
    "metadata": {
      "tags": ["important"]
    }
  }
}
```

**Get Document (with rendered HTML):**
```http
GET /api/v1/documents/:id
Authorization: Bearer <jwt_token>
```

**Get Raw Markdown:**
```http
GET /api/v1/documents/:id/raw
Authorization: Bearer <jwt_token>
```

**Export Document:**
```http
GET /api/v1/documents/:id/export
Authorization: Bearer <jwt_token>
```

### Visibility (Cross-Worker)

**View Other Workers:**
```http
GET /api/v1/visibility/workers
Authorization: Bearer <jwt_token>
```

Shows current workload stats for visible workers.

**View Activities:**
```http
GET /api/v1/visibility/activities
Authorization: Bearer <jwt_token>
```

**Query Parameters:**
- `worker_id` - Filter by specific worker
- `action` - Filter by action type
- `since` - Activities since timestamp
- `hours` - Activities within last N hours
- `page` - Page number
- `per_page` - Items per page (max 100)

### Polling

**General Updates:**
```http
GET /api/v1/poll/updates?since=2025-02-13T10:00:00Z
Authorization: Bearer <jwt_token>
```

**Query Parameters:**
- `since` - Timestamp to poll from (ISO8601 format)
- `include_tasks` - Include task updates (default: true)
- `include_activities` - Include activity updates (default: true)
- `include_workers` - Include worker status updates (default: true)
- `include_documents` - Include document updates (default: true)

**Document-Specific Polling:**
```http
GET /api/v1/poll/documents?since=2025-02-13T10:00:00Z
Authorization: Bearer <jwt_token>
```

**Query Parameters:**
- `since` - Timestamp to poll from
- `type` - Filter by document type
- `parent_id` - Filter by folder
- `worker_id` - Filter by creator

## Worker Roles & Permissions

### Role Hierarchy

| Role | Can Assign To | Can See All Tasks | Can Manage Workers |
|------|---------------|-------------------|-------------------|
| Admin | All | Yes | Yes |
| Operator | Executor, Viewer | Yes | No |
| Executor | - | Own only | No |
| Viewer | - | Own only | No |

### Document Permissions

| Role | View | Create | Update | Delete |
|------|------|--------|--------|--------|
| Admin | All | Yes | Any | Any |
| Operator | All | Yes | Own | Own |
| Executor | All | Yes | Own | Own |
| Viewer | All | Yes | Own | Own |

## Testing

Run the test suite:

```bash
# Run all specs
bundle exec rspec

# Run specific spec
bundle exec rspec spec/models/worker_spec.rb

# Run with documentation format
bundle exec rspec --format documentation
```

### Test Coverage

- Model specs for multi-tenancy and permissions
- Policy specs for authorization
- Request specs for API endpoints
- Service specs for JWT and authentication

## Document Storage

Documents are stored both in the database (metadata) and on disk (content).

### Storage Structure

```
storage/documents/
├── {organization_id}/
│   ├── {worker_id}/
│   │   ├── document-slug.md
│   │   └── another-doc.md
│   └── {worker_id}/
│       └── report-2025.md
```

### Markdown Support

The application supports basic Markdown syntax:

- Headers (# ## ###)
- Bold (**text**) and italic (*text*)
- Links ([text](url))
- Code blocks (```code```) and inline (`code`)
- Lists (- item or 1. item)

## Production Deployment

### Docker

A Dockerfile is included for containerized deployment:

```bash
docker build -t quorum .
docker run -p 3000:3000 -e RAILS_ENV=production quorum
```

### Environment-Specific Settings

**Production considerations:**

1. Use PostgreSQL instead of SQLite
2. Configure Redis for Solid Queue
3. Set `RAILS_MASTER_KEY` for credentials
4. Configure SSL/TLS
5. Set up proper logging
6. Configure background job workers

## Templates System

Create reusable templates for tasks, documents, and configurations.

### Template Types
- **task** - Task creation templates
- **document** - Document creation templates  
- **config** - Configuration templates
- **workflow** - Workflow automation templates

### Public vs Private Templates
- **Public templates** - Available to all organizations (super admin only)
- **Private templates** - Organization-specific

### API Endpoints

**List Templates:**
```http
GET /api/v1/templates
Authorization: Bearer <jwt_token>
```

**Query Parameters:**
- `type` - Filter by template type
- `category` - Filter by category
- `q` - Search by name/description
- `sort` - Sort by (popular, recent)

**List Public Templates:**
```http
GET /api/v1/templates/public
```

**Create Template:**
```http
POST /api/v1/templates
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "template": {
    "name": "Standard Task Template",
    "description": "Template for creating standard tasks",
    "template_type": "task",
    "category": "onboarding",
    "content": {
      "title": "New Task",
      "priority": "medium",
      "description": "Task description"
    },
    "is_public": false
  }
}
```

**Fork a Template:**
```http
POST /api/v1/templates/:id/fork
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "new_name": "My Custom Template"
}
```

Copies a public template to your organization.

## OpenClaw Distribution System

Distribute OpenClaw worker setups to local PCs.

### Setup Package Components
- **Docker Compose** - Container orchestration
- **Environment Template** - Configuration template
- **Setup Script** - Automated installation
- **Config Files** - Additional configuration
- **Required Templates** - Templates to include

### API Endpoints

**List Setup Packages:**
```http
GET /api/v1/setup_packages
Authorization: Bearer <jwt_token>
```

**Create Setup Package:**
```http
POST /api/v1/setup_packages
Authorization: Bearer <jwt_token>
Content-Type: application/json

{
  "setup_package": {
    "name": "Standard Worker Setup",
    "version": "1.0.0",
    "description": "Standard setup for OpenClaw workers",
    "docker_compose_content": "version: '3.8'...",
    "env_template": "API_BASE_URL=...",
    "config_files": {
      "config.yml": "setting: value"
    },
    "required_templates": [1, 2, 3]
  }
}
```

**Download Setup Package:**
```http
GET /api/v1/setup_packages/:id/download
Authorization: Bearer <jwt_token>
```

**Response:**
```json
{
  "docker_compose": "...",
  "env_template": "...",
  "config_files": {...},
  "setup_script": "...",
  "worker_registration_token": "...",
  "package_info": {
    "name": "Standard Worker Setup",
    "version": "1.0.0"
  }
}
```

### Worker Registration Flow

**1. Get Setup Config:**
```http
GET /api/v1/setup/config
```

**2. Download Package** (see above)

**3. Register Worker:**
```http
POST /api/v1/setup/register
Content-Type: application/json

{
  "registration_token": "token-from-download",
  "worker": {
    "name": "Local Worker 1",
    "description": "Worker on local PC",
    "role": "executor",
    "capabilities": ["task_execution"]
  }
}
```

**Response:**
```json
{
  "message": "Worker registered successfully",
  "worker": {
    "id": 10,
    "name": "Local Worker 1",
    "role": "executor"
  },
  "api_key": "abc123...",
  "token": "jwt-token...",
  "endpoints": {
    "api_base": "...",
    "poll": "...",
    "tasks": "..."
  }
}
```

### Local Setup Script Example

After downloading, run on the local PC:

```bash
# Download setup package
curl -o setup.json https://quorum.com/api/v1/setup_packages/1/download \
  -H "Authorization: Bearer <admin_token>"

# Extract and run setup
./setup.sh

# Register worker
curl -X POST https://quorum.com/api/v1/setup/register \
  -H "Content-Type: application/json" \
  -d '{
    "registration_token": "...",
    "worker": {
      "name": "Local Worker",
      "role": "executor"
    }
  }'

# Start worker
docker-compose up -d
```

## License

MIT License - See LICENSE file for details.

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Support

For issues and feature requests, please use the GitHub issue tracker.
