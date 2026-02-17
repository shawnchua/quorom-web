require "rails_helper"

RSpec.describe Worker, type: :model do
  describe "worker type validations" do
    let(:organization) { create(:organization) }

    context "human worker" do
      it "can have a password" do
        worker = build(:worker, :human, organization: organization, password: "password123")
        expect(worker).to be_valid
      end

      it "requires a password when creating new human worker" do
        worker = build(:worker, :human, organization: organization, password: nil, encrypted_password: "")
        expect(worker).not_to be_valid
        expect(worker.errors[:password]).to include("is too short (minimum is 6 characters)")
      end

      it "can use both email/password and API key" do
        worker = create(:worker, :human, organization: organization)
        api_key = worker.generate_api_key
        
        expect(worker.verify_api_key(api_key)).to be true
        expect(worker.valid_password?("password123")).to be true
      end
    end

    context "ai_agent worker" do
      it "cannot have a password" do
        worker = build(:worker, organization: organization, worker_type: "ai_agent")
        worker.password = "password123"
        worker.encrypted_password = BCrypt::Password.create("password123")
        
        expect(worker).not_to be_valid
        expect(worker.errors[:base]).to include("AI agents cannot have passwords")
      end

      it "does not require a password" do
        worker = build(:worker, :ai_agent, organization: organization)
        expect(worker).to be_valid
      end

      it "can only use API key authentication" do
        worker = create(:worker, :ai_agent, organization: organization)
        api_key = worker.generate_api_key
        
        expect(worker.verify_api_key(api_key)).to be true
        expect(worker.encrypted_password).to be_blank
      end
    end

    describe "worker type inclusion validation" do
      it "accepts valid worker types" do
        # Test human worker
        human_worker = build(:worker, worker_type: "human", organization: organization)
        expect(human_worker).to be_valid
        
        # Test AI agent worker (without password)
        ai_worker = build(:worker, :ai_agent, organization: organization)
        expect(ai_worker).to be_valid
      end

      it "rejects invalid worker types" do
        worker = build(:worker, organization: organization)
        worker.worker_type = "robot"
        
        expect(worker).not_to be_valid
        expect(worker.errors[:worker_type]).to include("is not included in the list")
      end
    end

    describe "#human? and #ai_agent? methods" do
      it "correctly identifies human workers" do
        worker = create(:worker, :human, organization: organization)
        expect(worker.human?).to be true
        expect(worker.ai_agent?).to be false
      end

      it "correctly identifies AI agent workers" do
        worker = create(:worker, :ai_agent, organization: organization)
        expect(worker.ai_agent?).to be true
        expect(worker.human?).to be false
      end
    end
  end
end