class Organization < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :workers, dependent: :destroy
  has_many :tasks, dependent: :destroy
  has_many :activities, dependent: :destroy
  has_many :documents, dependent: :destroy
  has_many :templates, dependent: :destroy
  has_many :setup_packages, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :conversations, dependent: :destroy
  has_many :messages, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9-]+\z/ }

  before_validation :generate_slug, on: :create

  scope :active, -> { where("settings IS NULL OR settings = '{}' OR settings NOT LIKE '%\"active\":false%'") }

  def setting(key, default = nil)
    parsed_settings = parse_settings
    parsed_settings&.dig(key.to_s) || default
  end

  def set_setting(key, value)
    parsed_settings = parse_settings || {}
    parsed_settings[key.to_s] = value
    self.settings = parsed_settings
    save!
  end

  private

  def parse_settings
    return nil if settings.nil?
    settings.is_a?(String) ? JSON.parse(settings) : settings
  rescue JSON::ParserError
    {}
  end

  def generate_slug
    return if slug.present?
    self.slug = name.to_s.downcase.gsub(/[^a-z0-9]+/, "-") if name.present?
  end
end
