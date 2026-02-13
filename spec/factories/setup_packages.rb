FactoryBot.define do
  factory :setup_package do
    name { "OpenClaw Standard Setup" }
    version { "1.0.0" }
    description { "Standard OpenClaw worker setup package" }
    docker_compose_content { default_docker_compose }
    env_template { default_env_template }
    setup_script { default_setup_script }
    config_files { { "config.yml" => "setting: value\n" } }
    required_templates { [] }
    is_active { true }
    download_count { 0 }
    association :organization

    trait :active do
      is_active { true }
    end

    trait :inactive do
      is_active { false }
    end

    trait :with_templates do
      required_templates { [1, 2, 3] }
    end

    trait :popular do
      download_count { 500 }
    end
  end
end

def default_docker_compose
  <<~YAML
    version: '3.8'
    services:
      openclaw-worker:
        image: openclaw/worker:latest
        container_name: openclaw-worker
        environment:
          - API_BASE_URL=${API_BASE_URL}
          - WORKER_API_KEY=${WORKER_API_KEY}
          - WORKER_ID=${WORKER_ID}
        volumes:
          - ./config:/app/config
        restart: unless-stopped
  YAML
end

def default_env_template
  <<~ENV
    # OpenClaw Worker Configuration
    API_BASE_URL=https://quorum.example.com/api/v1
    WORKER_API_KEY=your-api-key-here
    WORKER_ID=your-worker-id
    POLL_INTERVAL=300
    LOG_LEVEL=info
  ENV
end

def default_setup_script
  <<~SCRIPT
    #!/bin/bash
    set -e

    echo "Setting up OpenClaw Worker..."

    # Check prerequisites
    if ! command -v docker &> /dev/null; then
        echo "Error: Docker is not installed"
        exit 1
    fi

    # Create environment file
    cat > .env << EOF
    API_BASE_URL=https://quorum.example.com/api/v1
    EOF

    echo "Setup complete! Run 'docker-compose up -d' to start."
  SCRIPT
end
