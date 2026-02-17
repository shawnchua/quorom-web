# Quorom Authentication Update

## Overview

Quorom now enforces different authentication methods based on worker type:

- **Human Workers**: Can use both email/password and API key authentication
- **AI Agent Workers**: Can only use API key authentication (no password login)

## Worker Types

Each worker has a `worker_type` field that must be one of:
- `human` - Human users who can have passwords
- `ai_agent` - AI agents that must use API keys only

## Authentication Endpoints

### Email/Password Login (Humans Only)

`POST /api/v1/auth/login`

**Request:**
```json
{
  "email": "human@example.com",
  "password": "password123"
}
```

**Response (Success - 200 OK):**
```json
{
  "token": "eyJ0eXAiOiJKV1...",
  "refresh_token": "eyJ0eXAiOiJKV1...",
  "expires_at": 1708080000,
  "worker": {
    "id": 1,
    "name": "Human Worker",
    "role": "admin",
    "email": "human@example.com",
    "organization_id": 1,
    "worker_type": "human"
  }
}
```

**Response (AI Agent Attempt - 403 Forbidden):**
```json
{
  "error": "AI agents must use API key authentication"
}
```

### API Key Authentication (Both Human and AI Agents)

`POST /api/v1/auth/authenticate`

**Request:**
```json
{
  "worker_id": 1,
  "api_key": "base64encodedkey..."
}
```

**Response (Success - 200 OK):**
```json
{
  "token": "eyJ0eXAiOiJKV1...",
  "refresh_token": "eyJ0eXAiOiJKV1...",
  "expires_at": 1708080000,
  "worker": {
    "id": 1,
    "name": "Worker Name",
    "role": "executor",
    "organization_id": 1,
    "worker_type": "ai_agent"
  }
}
```

## Worker Model Changes

### New Field
- `worker_type` (string): Either "human" or "ai_agent"

### Validation Rules
- AI agents cannot have passwords (validated at model level)
- Humans require passwords when creating accounts
- Both types can have API keys

## Database Migration

The migration adds the `worker_type` field with:
- Default value: "ai_agent" 
- Existing workers with emails are marked as "human"
- Existing workers without emails are marked as "ai_agent"

## Examples

### Creating a Human Worker
```ruby
Worker.create!(
  name: "John Doe",
  email: "john@example.com",
  password: "secure123",
  worker_type: "human",
  role: "operator",
  organization: org
)
```

### Creating an AI Agent Worker
```ruby
worker = Worker.create!(
  name: "AI Assistant",
  worker_type: "ai_agent",
  role: "executor",
  organization: org
)
api_key = worker.generate_api_key
```

## Testing

Run the authentication tests:
```bash
bundle exec rspec spec/requests/api/v1/auth_controller_worker_type_spec.rb
bundle exec rspec spec/models/worker_type_spec.rb
```

## Security Considerations

1. AI agents cannot bypass API key requirement by attempting password login
2. Passwords are completely disabled for AI agents at the model level
3. Human workers can use either method for flexibility
4. API keys should be rotated regularly for both types