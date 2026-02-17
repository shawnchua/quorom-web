require "rails_helper"

RSpec.describe Api::V1::AuthController, type: :request do
  let(:organization) { create(:organization) }
  let(:human_worker) { create(:worker, organization: organization, worker_type: "human", email: "human@example.com", password: "password123") }
  let(:ai_agent_worker) { create(:worker, organization: organization, worker_type: "ai_agent", email: nil, password: nil) }

  describe "POST /api/v1/auth/login" do
    context "with human worker" do
      it "allows email/password authentication" do
        post api_v1_auth_login_path, params: {
          email: human_worker.email,
          password: "password123"
        }

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["token"]).to be_present
        expect(json["worker"]["worker_type"]).to eq("human")
      end

      it "rejects invalid password" do
        post api_v1_auth_login_path, params: {
          email: human_worker.email,
          password: "wrongpassword"
        }

        expect(response).to have_http_status(:unauthorized)
        json = JSON.parse(response.body)
        expect(json["error"]).to eq("Invalid email or password")
      end
    end

    context "with AI agent worker" do
      it "rejects email/password authentication even with valid credentials" do
        # First create an AI agent with email (which should not happen in practice)
        ai_with_email = create(:worker, 
          organization: organization, 
          worker_type: "ai_agent", 
          email: "ai@example.com",
          password: nil
        )

        post api_v1_auth_login_path, params: {
          email: ai_with_email.email,
          password: "anypassword"
        }

        expect(response).to have_http_status(:forbidden)
        json = JSON.parse(response.body)
        expect(json["error"]).to eq("AI agents must use API key authentication")
      end
    end
  end

  describe "POST /api/v1/auth/authenticate" do
    context "with human worker" do
      before do
        @api_key = human_worker.generate_api_key
      end

      it "allows API key authentication" do
        post api_v1_auth_authenticate_path, params: {
          worker_id: human_worker.id,
          api_key: @api_key
        }

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["token"]).to be_present
        expect(json["worker"]["worker_type"]).to eq("human")
      end
    end

    context "with AI agent worker" do
      before do
        @api_key = ai_agent_worker.generate_api_key
      end

      it "allows API key authentication" do
        post api_v1_auth_authenticate_path, params: {
          worker_id: ai_agent_worker.id,
          api_key: @api_key
        }

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["token"]).to be_present
        expect(json["worker"]["worker_type"]).to eq("ai_agent")
      end

      it "rejects invalid API key" do
        post api_v1_auth_authenticate_path, params: {
          worker_id: ai_agent_worker.id,
          api_key: "invalid_key"
        }

        expect(response).to have_http_status(:unauthorized)
        json = JSON.parse(response.body)
        expect(json["error"]).to eq("Invalid credentials")
      end
    end
  end
end