require 'rails_helper'

RSpec.describe Api::V1::AuthController, type: :request do
  let(:organization) { create(:organization) }
  let!(:worker) { create(:worker, organization: organization, email: 'test@quorom.local', password: 'password123') }

  describe 'POST /api/v1/auth/login' do
    context 'with valid credentials' do
      it 'returns a JWT token and worker info' do
        post '/api/v1/auth/login',
             params: {
               email: 'test@quorom.local',
               password: 'password123'
             }

        expect(response).to have_http_status(:ok)
        
        json = JSON.parse(response.body)
        expect(json['token']).to be_present
        expect(json['refresh_token']).to be_present
        expect(json['expires_at']).to be_present
        expect(json['worker']['id']).to eq(worker.id)
        expect(json['worker']['email']).to eq(worker.email)
        expect(json['worker']['name']).to eq(worker.name)
        expect(json['worker']['role']).to eq(worker.role)
      end

      it 'updates worker status to active' do
        worker.update!(status: 'idle')
        
        post '/api/v1/auth/login',
             params: {
               email: 'test@quorom.local',
               password: 'password123'
             }

        expect(response).to have_http_status(:ok)
        expect(worker.reload.status).to eq('active')
      end
    end

    context 'with invalid credentials' do
      it 'returns unauthorized with wrong password' do
        post '/api/v1/auth/login',
             params: {
               email: 'test@quorom.local',
               password: 'wrongpassword'
             }

        expect(response).to have_http_status(:unauthorized)
        json = JSON.parse(response.body)
        expect(json['error']).to eq('Invalid email or password')
      end

      it 'returns unauthorized with non-existent email' do
        post '/api/v1/auth/login',
             params: {
               email: 'nonexistent@quorom.local',
               password: 'password123'
             }

        expect(response).to have_http_status(:unauthorized)
        json = JSON.parse(response.body)
        expect(json['error']).to eq('Invalid email or password')
      end
    end
  end

  describe 'POST /api/v1/auth/authenticate' do
    let(:api_key) { worker.generate_api_key }

    context 'with valid API key' do
      it 'returns a JWT token and worker info' do
        post '/api/v1/auth/authenticate',
             params: {
               worker_id: worker.id,
               api_key: api_key
             }

        expect(response).to have_http_status(:ok)
        
        json = JSON.parse(response.body)
        expect(json['token']).to be_present
        expect(json['refresh_token']).to be_present
        expect(json['expires_at']).to be_present
        expect(json['worker']['id']).to eq(worker.id)
      end
    end

    context 'with invalid API key' do
      it 'returns unauthorized' do
        post '/api/v1/auth/authenticate',
             params: {
               worker_id: worker.id,
               api_key: 'invalid-api-key'
             }

        expect(response).to have_http_status(:unauthorized)
        json = JSON.parse(response.body)
        expect(json['error']).to eq('Invalid credentials')
      end
    end
  end

  describe 'POST /api/v1/auth/refresh' do
    let(:refresh_token) do
      JwtService.encode(
        { worker_id: worker.id, type: 'refresh' },
        7.days.from_now
      )
    end

    context 'with valid refresh token' do
      it 'returns a new access token' do
        post '/api/v1/auth/refresh',
             params: {
               refresh_token: refresh_token
             }

        expect(response).to have_http_status(:ok)
        
        json = JSON.parse(response.body)
        expect(json['token']).to be_present
        expect(json['expires_at']).to be_present
      end
    end

    context 'with invalid refresh token' do
      it 'returns unauthorized' do
        post '/api/v1/auth/refresh',
             params: {
               refresh_token: 'invalid-token'
             }

        expect(response).to have_http_status(:unauthorized)
        json = JSON.parse(response.body)
        expect(json['error']).to eq('Invalid refresh token')
      end
    end
  end
end