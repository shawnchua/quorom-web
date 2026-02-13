require 'rails_helper'

RSpec.describe Template, type: :model do
  describe 'associations' do
    it { should belong_to(:organization).optional }
    it { should belong_to(:parent_template).class_name('Template').optional }
    it { should have_many(:forks).class_name('Template').with_foreign_key('parent_template_id').dependent(:nullify) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }

    it 'validates inclusion of template_type' do
      expect(subject).to validate_inclusion_of(:template_type).in_array(Template::TEMPLATE_TYPES)
    end
  end

  describe 'type predicates' do
    let(:task_template) { build(:template, :task_template) }
    let(:document_template) { build(:template, :document_template) }
    let(:config_template) { build(:template, :config_template) }
    let(:workflow_template) { build(:template, :workflow_template) }

    describe '#task_template?' do
      it { expect(task_template).to be_task_template }
      it { expect(document_template).not_to be_task_template }
    end

    describe '#document_template?' do
      it { expect(document_template).to be_document_template }
      it { expect(task_template).not_to be_document_template }
    end

    describe '#config_template?' do
      it { expect(config_template).to be_config_template }
      it { expect(task_template).not_to be_config_template }
    end

    describe '#workflow_template?' do
      it { expect(workflow_template).to be_workflow_template }
      it { expect(task_template).not_to be_workflow_template }
    end
  end

  describe 'public/private' do
    let(:public_template) { build(:template, :public) }
    let(:private_template) { build(:template, :private) }

    describe '#public?' do
      it { expect(public_template).to be_public }
      it { expect(private_template).not_to be_public }
    end

    describe '#private?' do
      it { expect(private_template).to be_private }
      it { expect(public_template).not_to be_private }
    end
  end

  describe '#forked?' do
    let(:original) { create(:template) }
    let(:fork) { create(:template, parent_template: original) }

    it 'returns true for forked template' do
      expect(fork).to be_forked
    end

    it 'returns false for original template' do
      expect(original).not_to be_forked
    end
  end

  describe '#increment_usage!' do
    let(:template) { create(:template, usage_count: 5) }

    it 'increments usage count' do
      expect { template.increment_usage! }.to change { template.reload.usage_count }.by(1)
    end
  end

  describe '#fork_to_organization' do
    let(:public_template) { create(:template, :public) }
    let(:target_org) { create(:organization) }

    it 'creates a copy in target organization' do
      fork = public_template.fork_to_organization(target_org)
      expect(fork).to be_persisted
      expect(fork.organization).to eq(target_org)
      expect(fork.parent_template).to eq(public_template)
      expect(fork).not_to be_public
    end

    it 'allows custom name' do
      fork = public_template.fork_to_organization(target_org, new_name: "Custom Name")
      expect(fork.name).to eq("Custom Name")
    end

    it 'returns nil if forking to same organization' do
      org = create(:organization)
      template = create(:template, organization: org)
      expect(template.fork_to_organization(org)).to be_nil
    end
  end

  describe 'apply methods' do
    describe '#apply_to_task' do
      let(:task_template) { create(:template, :task_template, content: { "title" => "Template Title", "priority" => "high" }) }

      it 'merges template content with provided attributes' do
        result = task_template.apply_to_task({ "assignee_id" => 1 })
        expect(result["title"]).to eq("Template Title")
        expect(result["priority"]).to eq("high")
        expect(result["assignee_id"]).to eq(1)
      end

      it 'increments usage count' do
        expect { task_template.apply_to_task({}) }.to change { task_template.reload.usage_count }.by(1)
      end

      it 'returns nil for non-task templates' do
        doc_template = create(:template, :document_template)
        expect(doc_template.apply_to_task({})).to be_nil
      end
    end

    describe '#apply_to_document' do
      let(:document_template) { create(:template, :document_template, content: { "title" => "Doc Title", "document_type" => "note" }) }

      it 'merges template content with provided attributes' do
        result = document_template.apply_to_document({ "content" => "Custom content" })
        expect(result["title"]).to eq("Doc Title")
        expect(result["document_type"]).to eq("note")
        expect(result["content"]).to eq("Custom content")
      end
    end

    describe '#apply_config' do
      let(:config_template) { create(:template, :config_template, content: { "setting1" => "value1" }) }

      it 'returns config content' do
        result = config_template.apply_config
        expect(result["setting1"]).to eq("value1")
      end
    end
  end

  describe 'scopes' do
    let!(:public_template) { create(:template, :public) }
    let!(:private_template) { create(:template, :private) }
    let!(:task_template) { create(:template, :task_template) }
    let!(:document_template) { create(:template, :document_template) }

    describe '.public_templates' do
      it 'returns only public templates' do
        expect(Template.public_templates).to include(public_template)
        expect(Template.public_templates).not_to include(private_template)
      end
    end

    describe '.private_templates' do
      it 'returns only private templates' do
        expect(Template.private_templates).to include(private_template)
        expect(Template.private_templates).not_to include(public_template)
      end
    end

    describe '.by_type' do
      it 'filters by template type' do
        expect(Template.by_type("task")).to include(task_template)
        expect(Template.by_type("task")).not_to include(document_template)
      end
    end
  end
end
