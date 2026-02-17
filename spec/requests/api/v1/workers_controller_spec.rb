require 'rails_helper'

RSpec.describe Api::V1::WorkersController, type: :request do
  let(:organization) { create(:organization) }
  let(:admin_worker) { create(:worker, :admin, organization: organization, password: 'oldpassword') }
  let(:regular_worker) { create(:worker, :executor, organization: organization, password: 'password123') }
  let(:token) { JwtService.encode(worker_id: admin_worker.id, organization_id: organization.id, role: admin_worker.role) }
  let(:regular_token) { JwtService.encode(worker_id: regular_worker.id, organization_id: organization.id, role: regular_worker.role) }
  let(:headers) { { 'Authorization' => "Bearer #{token}" } }
  let(:regular_headers) { { 'Authorization' => "Bearer #{regular_token}" } }

  describe 'PATCH /api/v1/workers/me/password' do
    context 'when authenticated' do
      it 'updates password with valid credentials' do
        patch '/api/v1/workers/me/password',
              params: {
                current_password: 'oldpassword',
                new_password: 'newpassword123',
                new_password_confirmation: 'newpassword123'
              },
              headers: headers

        expect(response).to have_http_status(:ok)
        expect(json_response['message']).to eq('Password updated successfully')
        
        # Verify the password was changed
        admin_worker.reload
        expect(admin_worker.valid_password?('newpassword123')).to be true
      end

      it 'returns error with invalid current password' do
        patch '/api/v1/workers/me/password',
              params: {
                current_password: 'wrongpassword',
                new_password: 'newpassword123',
                new_password_confirmation: 'newpassword123'
              },
              headers: regular_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response['errors']).to include('Current password is invalid')
      end

      it 'returns error when passwords do not match' do
        patch '/api/v1/workers/me/password',
              params: {
                current_password: 'password123',
                new_password: 'newpassword123',
                new_password_confirmation: 'differentpassword'
              },
              headers: regular_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response['errors']).to include("New password confirmation doesn't match Password")
      end

      it 'returns error when new password is too short' do
        patch '/api/v1/workers/me/password',
              params: {
                current_password: 'password123',
                new_password: 'short',
                new_password_confirmation: 'short'
              },
              headers: regular_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response['errors']).to include('Password is too short (minimum is 6 characters)')
      end

      it 'logs activity when password is changed successfully' do
        expect {
          patch '/api/v1/workers/me/password',
                params: {
                  current_password: 'password123',
                  new_password: 'newpassword123',
                  new_password_confirmation: 'newpassword123'
                },
                headers: regular_headers
        }.to change { regular_worker.activities.count }.by(1)

        activity = regular_worker.activities.last
        expect(activity.action).to eq('password_changed')
        expect(activity.description).to eq('Password updated successfully')
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        patch '/api/v1/workers/me/password',
              params: {
                current_password: 'oldpassword',
                new_password: 'newpassword123',
                new_password_confirmation: 'newpassword123'
              }

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/workers/:id/details' do
    let(:worker_with_tasks) { create(:worker, organization: organization) }
    let(:task1) { create(:task, assignee_worker: worker_with_tasks, status: 'pending', organization: organization) }
    let(:task2) { create(:task, assignee_worker: worker_with_tasks, status: 'in_progress', started_at: 1.hour.ago, organization: organization) }
    let(:task3) { create(:task, assignee_worker: worker_with_tasks, status: 'completed', started_at: 2.days.ago, completed_at: 1.day.ago, organization: organization) }
    
    before do
      task1
      task2
      task3
      create_list(:activity, 5, worker: worker_with_tasks, organization: organization)
    end

    context 'when authenticated as admin' do
      it 'returns comprehensive worker details' do
        get "/api/v1/workers/#{worker_with_tasks.id}/details", headers: headers

        expect(response).to have_http_status(:ok)
        
        data = json_response['data']
        attributes = data['attributes']
        
        # Check worker profile
        expect(data['id']).to eq(worker_with_tasks.id.to_s)
        expect(attributes['name']).to eq(worker_with_tasks.name)
        expect(attributes['email']).to eq(worker_with_tasks.email)
        expect(attributes['role']).to eq(worker_with_tasks.role)
        expect(attributes['status']).to eq(worker_with_tasks.status)
        expect(attributes['worker_type']).to eq(worker_with_tasks.worker_type)
        expect(attributes['organization']).to include(
          'id' => organization.id,
          'name' => organization.name
        )

        # Check tasks
        expect(attributes['tasks']).to include(
          'pending' => 1,
          'in_progress' => 1,
          'completed' => 1,
          'failed' => 0
        )
        expect(attributes['tasks']['recent_pending']).to be_an(Array)
        expect(attributes['tasks']['recent_in_progress']).to be_an(Array)
        expect(attributes['tasks']['recent_completed']).to be_an(Array)

        # Check activities
        expect(attributes['activities']['recent']).to be_an(Array)
        expect(attributes['activities']['recent'].size).to eq(5)
        expect(attributes['activities']['total_this_week']).to be_a(Integer)

        # Check current task
        expect(attributes['current_task']).to include(
          'id' => task2.id,
          'title' => task2.title
        )

        # Check performance metrics
        expect(attributes['performance']).to include(
          'tasks_completed_count' => 1,
          'average_completion_time_seconds' => be_a(Integer)
        )
        expect(attributes['performance']['recent_activity_timeline']).to be_an(Array)
      end
    end

    context 'when authenticated as the worker themselves' do
      let(:worker_token) { JwtService.encode(worker_id: worker_with_tasks.id, organization_id: organization.id, role: worker_with_tasks.role) }
      let(:worker_headers) { { 'Authorization' => "Bearer #{worker_token}" } }

      it 'allows worker to view their own details' do
        get "/api/v1/workers/#{worker_with_tasks.id}/details", headers: worker_headers

        expect(response).to have_http_status(:ok)
        data = json_response['data']
        expect(data['id']).to eq(worker_with_tasks.id.to_s)
      end
    end

    context 'when trying to view another worker\'s details as non-admin' do
      let(:other_worker) { create(:worker, organization: organization) }

      it 'returns unauthorized' do
        get "/api/v1/workers/#{other_worker.id}/details", headers: regular_headers

        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get "/api/v1/workers/#{worker_with_tasks.id}/details"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end