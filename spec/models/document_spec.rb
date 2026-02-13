require 'rails_helper'

RSpec.describe Document, type: :model do
  describe 'associations' do
    it { should belong_to(:organization) }
    it { should belong_to(:worker) }
    it { should belong_to(:parent).class_name('Document').optional }
    it { should have_many(:children).class_name('Document').with_foreign_key('parent_id').dependent(:nullify) }
  end

  describe 'validations' do
    it { should validate_presence_of(:title) }
    it { should validate_inclusion_of(:document_type).in_array(Document::DOCUMENT_TYPES) }
  end

  describe 'slug validation' do
    let(:organization) { create(:organization) }
    let!(:existing_doc) { create(:document, organization: organization, slug: "existing-slug") }

    it 'validates uniqueness of slug within organization' do
      new_doc = build(:document, organization: organization, slug: "existing-slug")
      expect(new_doc).not_to be_valid
    end

    it 'allows same slug in different organizations' do
      other_org = create(:organization)
      new_doc = build(:document, organization: other_org, slug: "existing-slug")
      expect(new_doc).to be_valid
    end
  end

  describe 'document type predicates' do
    let(:folder) { build(:document, :folder) }
    let(:note) { build(:document, :note) }
    let(:report) { build(:document, :report) }
    let(:kb) { build(:document, :knowledge_base) }
    let(:attachment) { build(:document, :task_attachment) }

    describe '#folder?' do
      it { expect(folder).to be_folder }
      it { expect(note).not_to be_folder }
    end

    describe '#note?' do
      it { expect(note).to be_note }
      it { expect(report).not_to be_note }
    end

    describe '#report?' do
      it { expect(report).to be_report }
      it { expect(note).not_to be_report }
    end

    describe '#knowledge_base?' do
      it { expect(kb).to be_knowledge_base }
      it { expect(note).not_to be_knowledge_base }
    end

    describe '#task_attachment?' do
      it { expect(attachment).to be_task_attachment }
      it { expect(note).not_to be_task_attachment }
    end
  end

  describe 'slug generation' do
    it 'generates slug from title on create' do
      doc = create(:document, title: "My Test Document", slug: nil)
      expect(doc.slug).to eq("my-test-document")
    end

    it 'preserves custom slug if provided' do
      doc = create(:document, title: "My Test Document", slug: "custom-slug")
      expect(doc.slug).to eq("custom-slug")
    end

    it 'handles special characters in title' do
      doc = create(:document, title: "Test & Document! (v2)", slug: nil)
      expect(doc.slug).to eq("test-document-v2")
    end

    it 'generates unique slugs for duplicate titles' do
      org = create(:organization)
      doc1 = create(:document, organization: org, title: "Same Title", slug: nil)
      doc2 = create(:document, organization: org, title: "Same Title", slug: nil)

      expect(doc1.slug).to eq("same-title")
      expect(doc2.slug).to eq("same-title-1")
    end
  end

  describe 'file storage' do
    let(:document) { create(:document, content: "# Test Content") }

    describe '#storage_directory' do
      it 'returns the correct storage path' do
        expect(document.storage_directory).to eq(
          Rails.root.join("storage", "documents", document.organization_id.to_s, document.worker_id.to_s)
        )
      end
    end

    describe '#full_storage_path' do
      it 'returns the full file path' do
        expect(document.full_storage_path.to_s).to end_with("#{document.slug}.md")
      end
    end

    describe '#filename' do
      it 'returns the filename with .md extension' do
        expect(document.filename).to eq("#{document.slug}.md")
      end
    end

    describe 'after_save callback' do
      it 'writes content to file after save' do
        document.update!(content: "Updated content")
        expect(File).to exist(document.full_storage_path)
        expect(File.read(document.full_storage_path)).to eq("Updated content")
      end

      it 'does not write for folders' do
        folder = create(:document, :folder)
        expect(File).not_to exist(folder.full_storage_path)
      end
    end

    describe 'after_destroy callback' do
      it 'deletes the file when document is destroyed' do
        document.export_to_file
        expect(File).to exist(document.full_storage_path)

        document.destroy
        expect(File).not_to exist(document.full_storage_path)
      end
    end
  end

  describe 'markdown rendering' do
    let(:document) { build(:document, content: content) }

    context 'with headers' do
      let(:content) { "# Heading 1\n## Heading 2\n### Heading 3" }

      it 'renders h1 tags' do
        expect(document.render_markdown).to include("<h1>")
      end

      it 'renders h2 tags' do
        expect(document.render_markdown).to include("<h2>")
      end

      it 'renders h3 tags' do
        expect(document.render_markdown).to include("<h3>")
      end
    end

    context 'with bold and italic' do
      let(:content) { "**bold** and *italic* and __also bold__ and _also italic_" }

      it 'renders bold text' do
        expect(document.render_markdown).to include("<strong>")
      end

      it 'renders italic text' do
        expect(document.render_markdown).to include("<em>")
      end
    end

    context 'with links' do
      let(:content) { "[Link text](https://example.com)" }

      it 'renders anchor tags' do
        expect(document.render_markdown).to include('<a href="https://example.com">')
      end
    end

    context 'with code' do
      let(:content) { "`inline code` and ```code block```" }

      it 'renders inline code' do
        expect(document.render_markdown).to include("<code>")
      end
    end
  end

  describe 'word count and reading time' do
    let(:document) { build(:document, content: content) }

    describe '#word_count' do
      let(:content) { "This is a test document with eight words total." }

      it 'counts words correctly' do
        expect(document.word_count).to eq(9)
      end

      it 'returns 0 for empty content' do
        document.content = ""
        expect(document.word_count).to eq(0)
      end
    end

    describe '#reading_time' do
      let(:content) { "word " * 400 } # 400 words

      it 'calculates reading time based on 200 wpm' do
        expect(document.reading_time).to eq(2) # 2 minutes
      end
    end
  end

  describe 'hierarchy methods' do
    let!(:root_doc) { create(:document, title: "Root") }
    let!(:child_doc) { create(:document, title: "Child", parent: root_doc, organization: root_doc.organization, worker: root_doc.worker) }
    let!(:grandchild_doc) { create(:document, title: "Grandchild", parent: child_doc, organization: root_doc.organization, worker: root_doc.worker) }
    let!(:sibling_doc) { create(:document, title: "Sibling", parent: root_doc, organization: root_doc.organization, worker: root_doc.worker) }

    describe '#breadcrumb' do
      it 'returns all ancestors including self' do
        expect(grandchild_doc.breadcrumb).to eq([root_doc, child_doc, grandchild_doc])
      end

      it 'returns only self for root document' do
        expect(root_doc.breadcrumb).to eq([root_doc])
      end
    end

    describe '#ancestors' do
      it 'returns all ancestors excluding self' do
        expect(grandchild_doc.ancestors).to eq([root_doc, child_doc])
      end

      it 'returns empty array for root document' do
        expect(root_doc.ancestors).to be_empty
      end
    end

    describe '#descendants' do
      it 'returns all descendants' do
        descendants = root_doc.descendants
        expect(descendants).to include(child_doc)
        expect(descendants).to include(grandchild_doc)
        expect(descendants).to include(sibling_doc)
        expect(descendants).not_to include(root_doc)
      end
    end

    describe '#siblings' do
      it 'returns siblings excluding self' do
        expect(child_doc.siblings).to include(sibling_doc)
        expect(child_doc.siblings).not_to include(child_doc)
        expect(child_doc.siblings).not_to include(grandchild_doc)
      end
    end

    describe '#move_to' do
      let!(:new_parent) { create(:document, :folder, organization: root_doc.organization, worker: root_doc.worker) }

      it 'moves document to new parent' do
        child_doc.move_to(new_parent)
        expect(child_doc.reload.parent).to eq(new_parent)
      end

      it 'prevents moving to self' do
        expect(root_doc.move_to(root_doc)).to be false
      end

      it 'prevents circular reference' do
        expect(root_doc.move_to(grandchild_doc)).to be false
      end
    end
  end

  describe '#duplicate' do
    let(:document) { create(:document, title: "Original", content: "Original content") }

    it 'creates a copy with new title' do
      copy = document.duplicate(new_title: "Copy")
      expect(copy.title).to eq("Copy")
      expect(copy.content).to eq(document.content)
      expect(copy.id).not_to eq(document.id)
    end

    it 'appends (Copy) if no title provided' do
      copy = document.duplicate
      expect(copy.title).to eq("Original (Copy)")
    end
  end

  describe 'scopes' do
    let!(:note) { create(:document, :note) }
    let!(:report) { create(:document, :report) }
    let!(:folder) { create(:document, :folder) }
    let!(:child_doc) { create(:document, parent: folder) }

    describe '.by_type' do
      it 'filters by document type' do
        expect(Document.by_type("note")).to include(note)
        expect(Document.by_type("note")).not_to include(report)
      end
    end

    describe '.root_documents' do
      it 'returns documents without parent' do
        expect(Document.root_documents).to include(note, report, folder)
        expect(Document.root_documents).not_to include(child_doc)
      end
    end

    describe '.in_folder' do
      it 'returns children of specified parent' do
        expect(Document.in_folder(folder.id)).to include(child_doc)
        expect(Document.in_folder(folder.id)).not_to include(note)
      end
    end

    describe '.search' do
      let!(:searchable_doc) { create(:document, title: "Unique Search Title", content: "Searchable content here") }

      it 'searches in title' do
        expect(Document.search("Unique")).to include(searchable_doc)
      end

      it 'searches in content' do
        expect(Document.search("Searchable")).to include(searchable_doc)
      end

      it 'is case insensitive' do
        expect(Document.search("unique")).to include(searchable_doc)
      end
    end
  end

  describe 'metadata methods' do
    let(:document) { create(:document, metadata: { "key1" => "value1", "key2" => "value2" }) }

    describe '#metadata_value' do
      it 'returns value for existing key' do
        expect(document.metadata_value(:key1)).to eq("value1")
      end

      it 'returns default for missing key' do
        expect(document.metadata_value(:missing, "default")).to eq("default")
      end
    end

    describe '#set_metadata' do
      it 'sets a new metadata value' do
        document.set_metadata(:new_key, "new_value")
        expect(document.reload.metadata_value(:new_key)).to eq("new_value")
      end
    end
  end
end
