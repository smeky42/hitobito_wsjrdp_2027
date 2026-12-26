# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A text or Liquid template that other templates use by
# {% render "key" %} (doc/wsjrdp/text_blocks.md).
class WsjrdpTextBlock < ActiveRecord::Base
  DEFAULT_NAMESPACE = "texts"
  PLAIN = "plain"
  LIQUID = "liquid"
  FORMATS = [PLAIN, LIQUID].freeze
  # The namespace and the category of the signatures.
  SIGNATURE = "signature"
  NAME_PATTERN = "[a-z][a-z0-9_]*"
  NAME_FORMAT = /\A#{NAME_PATTERN}\z/
  # A key can also name a person, as "person:65".
  KEY_PATTERN = "(#{NAME_PATTERN}|person:[1-9][0-9]*)"
  KEY_FORMAT = /\A#{KEY_PATTERN}\z/

  belongs_to :person, class_name: "::Person", optional: true

  has_paper_trail

  normalizes :namespace, :key, :name, with: ->(text) { text.strip }
  normalizes :category, with: ->(text) { text.strip.presence }
  normalizes :body, with: ->(text) { text.gsub("\r\n", "\n") }

  before_validation :take_person_of_key

  validates :name, presence: true
  validates :namespace, format: {with: NAME_FORMAT, message: :not_a_name}
  validates :key, format: {with: KEY_FORMAT, message: :not_a_key}
  validates :category, format: {with: NAME_FORMAT, message: :not_a_name}, allow_nil: true
  validates :key, uniqueness: {scope: :namespace}
  validate :person_of_key_exists, if: :key_changed?
  validates :format, inclusion: {in: FORMATS}
  validate :body_syntax
  validate :still_found_where_used, on: :update

  before_destroy { throw(:abort) if used? }

  scope :named, lambda { |full_name|
    namespace, key = full_name.split("/", 2)
    where(namespace: namespace, key: key)
  }

  scope :signatures, -> { where(namespace: SIGNATURE).order(Arel.sql("person_id IS NOT NULL"), :name, :id) }

  # "greeting" and "texts/greeting" name the same text.
  def self.full_name(name) = name.include?("/") ? name : "#{DEFAULT_NAMESPACE}/#{name}"

  # The full names of the texts a template renders.
  def self.names_in(source) = Wsjrdp::LiquidTemplate.block_names(source).map { |name| full_name(name) }

  # The full names there is no text for.
  def self.missing(full_names) = full_names.reject { |name| named(name).exists? }

  def self.lookup(name) = named(full_name(name)).first

  def self.signature_of(person) = lookup("#{SIGNATURE}/person:#{person.id}")

  def full_name = "#{namespace}/#{key}"

  # The name for the render tag.
  def render_name = (namespace == DEFAULT_NAMESPACE) ? key : full_name

  def to_s(_format = :default) = name

  def liquid? = format == LIQUID

  # The body as a Liquid template.
  def liquid_source = liquid? ? body : Wsjrdp::LiquidTemplate.escape(body)

  # The full names of the texts the body renders.
  def rendered_names = liquid? ? self.class.names_in(body) : []

  # The full names the body renders but there is no text for.
  def missing_names = self.class.missing(rendered_names)

  # The other texts and the mail templates that use this one by the name it is saved under.
  def used_by
    @used_by ||= (self.class.where(format: LIQUID).where.not(id: id) + WsjrdpMailTemplate.all)
      .select { |template| template.rendered_names.include?(saved_full_name) }
  end

  def used? = used_by.any?

  def reload(*)
    @used_by = nil
    super
  end

  private

  def person_id_of_key = key.to_s[/\Aperson:(\d+)\z/, 1]

  def take_person_of_key
    self.person = Person.find_by(id: person_id_of_key) if person_id_of_key
  end

  def person_of_key_exists
    errors.add(:key, :no_person) if person_id_of_key && person.nil?
  end

  def saved_full_name = "#{namespace_in_database}/#{key_in_database}"

  def still_found_where_used
    return unless (changed & %w[namespace key]).any? && used?

    errors.add(:key, :used, texts: used_by.map(&:name).join(", "))
  end

  def body_syntax
    return unless liquid?

    Wsjrdp::LiquidTemplate.syntax_problems(body).each { |problem| errors.add(:body, problem) }
  end
end
