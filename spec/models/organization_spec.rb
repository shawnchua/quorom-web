require 'rails_helper'

RSpec.describe Organization, type: :model do
  describe 'associations' do
    it { should have_many(:users).dependent(:destroy) }
    it { should have_many(:workers).dependent(:destroy) }
    it { should have_many(:tasks).dependent(:destroy) }
    it { should have_many(:activities).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:slug) }
    it { should validate_uniqueness_of(:slug) }
  end

  describe 'slug generation' do
    it 'generates a slug from name on create' do
      org = create(:organization, name: "Test Organization", slug: nil)
      expect(org.slug).to eq("test-organization")
    end

    it 'preserves custom slug if provided' do
      org = create(:organization, name: "Test Organization", slug: "custom-slug")
      expect(org.slug).to eq("custom-slug")
    end
  end

  describe 'settings' do
    let(:organization) { create(:organization, settings: { "theme" => "dark", "notifications" => true }) }

    describe '#setting' do
      it 'returns the setting value' do
        expect(organization.setting(:theme)).to eq("dark")
      end

      it 'returns default for missing key' do
        expect(organization.setting(:missing, "default")).to eq("default")
      end
    end

    describe '#set_setting' do
      it 'sets a new setting' do
        organization.set_setting(:new_key, "new_value")
        expect(organization.reload.setting(:new_key)).to eq("new_value")
      end
    end
  end

  describe 'scopes' do
    describe '.active' do
      let!(:active_org) { create(:organization) }
      let!(:inactive_org) { create(:organization, :inactive) }

      it 'returns only active organizations' do
        expect(Organization.active).to include(active_org)
        expect(Organization.active).not_to include(inactive_org)
      end
    end
  end
end
