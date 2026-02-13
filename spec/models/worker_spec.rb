require 'rails_helper'

RSpec.describe Worker, type: :model do
  describe 'associations' do
    it { should belong_to(:organization) }
    it { should have_many(:created_tasks).class_name('Task').with_foreign_key('creator_worker_id').dependent(:nullify) }
    it { should have_many(:assigned_tasks).class_name('Task').with_foreign_key('assignee_worker_id').dependent(:nullify) }
    it { should have_many(:activities).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_inclusion_of(:role).in_array(Worker::ROLES) }
    it { should validate_inclusion_of(:status).in_array(Worker::STATUSES) }
  end

  describe 'role methods' do
    let(:admin) { build(:worker, :admin) }
    let(:operator) { build(:worker, :operator) }
    let(:executor) { build(:worker, :executor) }
    let(:viewer) { build(:worker, :viewer) }

    describe '#admin?' do
      it { expect(admin).to be_admin }
      it { expect(operator).not_to be_admin }
    end

    describe '#operator?' do
      it { expect(operator).to be_operator }
      it { expect(admin).not_to be_operator }
    end

    describe '#executor?' do
      it { expect(executor).to be_executor }
      it { expect(viewer).not_to be_executor }
    end

    describe '#viewer?' do
      it { expect(viewer).to be_viewer }
      it { expect(executor).not_to be_viewer }
    end
  end

  describe '#can_assign_tasks?' do
    it 'returns true for admin' do
      expect(build(:worker, :admin)).to be_can_assign_tasks
    end

    it 'returns true for operator' do
      expect(build(:worker, :operator)).to be_can_assign_tasks
    end

    it 'returns false for executor' do
      expect(build(:worker, :executor)).not_to be_can_assign_tasks
    end

    it 'returns false for viewer' do
      expect(build(:worker, :viewer)).not_to be_can_assign_tasks
    end
  end

  describe '#can_assign_to?' do
    let(:admin) { create(:worker, :admin) }
    let(:operator) { create(:worker, :operator) }
    let(:executor) { create(:worker, :executor) }
    let(:viewer) { create(:worker, :viewer) }

    context 'when admin' do
      it 'can assign to any worker' do
        expect(admin.can_assign_to?(operator)).to be true
        expect(admin.can_assign_to?(executor)).to be true
        expect(admin.can_assign_to?(viewer)).to be true
      end
    end

    context 'when operator' do
      it 'can assign to executors and viewers' do
        expect(operator.can_assign_to?(executor)).to be true
        expect(operator.can_assign_to?(viewer)).to be true
      end

      it 'cannot assign to admins or operators' do
        expect(operator.can_assign_to?(admin)).to be false
        expect(operator.can_assign_to?(build(:worker, :operator))).to be false
      end
    end

    context 'when executor' do
      it 'cannot assign to anyone' do
        expect(executor.can_assign_to?(viewer)).to be false
      end
    end
  end

  describe '#can_update_task?' do
    let(:worker) { create(:worker, :executor) }
    let(:other_worker) { create(:worker, :executor, organization: worker.organization) }
    let(:admin) { create(:worker, :admin, organization: worker.organization) }
    let(:task) { create(:task, assignee_worker: worker) }
    let(:other_task) { create(:task, assignee_worker: other_worker) }

    it 'returns true for own assigned task' do
      expect(worker.can_update_task?(task)).to be true
    end

    it 'returns false for task assigned to another worker' do
      expect(worker.can_update_task?(other_task)).to be false
    end

    it 'returns true for admin on any task' do
      expect(admin.can_update_task?(other_task)).to be true
    end
  end

  describe 'API key management' do
    let(:worker) { create(:worker) }

    describe '#generate_api_key' do
      it 'generates and stores a hashed API key' do
        api_key = worker.generate_api_key
        expect(api_key).to be_present
        expect(worker.reload.api_key_hash).to be_present
        expect(worker.api_key_last_rotated_at).to be_present
      end

      it 'returns different keys on each call' do
        key1 = worker.generate_api_key
        key2 = worker.generate_api_key
        expect(key1).not_to eq(key2)
      end
    end

    describe '#verify_api_key' do
      let!(:api_key) { worker.generate_api_key }

      it 'returns true for valid key' do
        expect(worker.verify_api_key(api_key)).to be true
      end

      it 'returns false for invalid key' do
        expect(worker.verify_api_key("invalid-key")).to be false
      end

      it 'returns false when no key is set' do
        worker.clear_api_key
        expect(worker.verify_api_key(api_key)).to be false
      end
    end

    describe '#clear_api_key' do
      it 'removes the API key' do
        worker.generate_api_key
        worker.clear_api_key
        expect(worker.reload.api_key_hash).to be_nil
      end
    end
  end

  describe 'capabilities' do
    let(:worker) { create(:worker, capabilities: ["read", "write"]) }

    describe '#capability?' do
      it 'returns true for existing capability' do
        expect(worker.capability?(:read)).to be true
      end

      it 'returns false for missing capability' do
        expect(worker.capability?(:delete)).to be false
      end
    end

    describe '#add_capability' do
      it 'adds a new capability' do
        worker.add_capability(:execute)
        expect(worker.reload.capabilities).to include("execute")
      end

      it 'does not duplicate capabilities' do
        worker.add_capability(:read) # Already has "read" from factory
        capabilities_array = worker.reload.capabilities.is_a?(String) ? JSON.parse(worker.capabilities) : worker.capabilities
        expect(capabilities_array).to eq(["read", "write"])
      end
    end

    describe '#remove_capability' do
      it 'removes a capability' do
        worker.remove_capability(:read)
        expect(worker.reload.capabilities).not_to include("read")
      end
    end
  end

  describe '#log_activity' do
    let(:worker) { create(:worker) }

    it 'creates an activity record' do
      expect {
        worker.log_activity("test_action", description: "Test description")
      }.to change(worker.activities, :count).by(1)
    end

    it 'sets correct attributes' do
      activity = worker.log_activity("test_action", description: "Test description")
      expect(activity.action).to eq("test_action")
      expect(activity.description).to eq("Test description")
      expect(activity.organization).to eq(worker.organization)
    end
  end
end
