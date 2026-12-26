# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A mail to a person: subject and text as Liquid templates, who gets it and
# who sends it (doc/wsjrdp/mail_templates.md).
class WsjrdpMailTemplate < ActiveRecord::Base
  TEXT = "text"
  # Body kind => the columns it needs.
  BODY_KINDS = {
    TEXT => [:text_body],
    "html" => [:html_body],
    "html_auto_text" => [:html_body],
    "html_text" => [:html_body, :text_body]
  }.freeze
  SUPPORTED_BODY_KINDS = [TEXT].freeze
  ATTACHMENTS = %w[deregistration_form deregistration_confirmation].freeze
  ADDRESS_LISTS = %i[extra_to extra_cc extra_bcc reply_to].freeze
  RECIPIENT_RULES = %w[none mailing mailing_with_sepa sepa_mailing deregistration].freeze
  NO_SENT_MAILBOX = "none"
  # The signature of whoever sends the mail.
  SENDING_PERSON = ":sending_person"
  SIGNATURE_KIND_FORMAT = %r{\A(#{SENDING_PERSON}|#{WsjrdpTextBlock::NAME_PATTERN}/#{WsjrdpTextBlock::KEY_PATTERN})\z}
  NAMED_ADDRESS = /\A[^<>,;\r\n]+<([^<>]+)>\z/

  has_paper_trail

  normalizes :namespace, :key, :name, :subject, with: ->(text) { text.strip }
  normalizes :category, :signature_kind, :from, :mail_from, :sent_mailbox, with: ->(text) { text.strip.presence }
  normalizes :text_body, :html_body, with: ->(text) { text.gsub("\r\n", "\n") }
  normalizes(*ADDRESS_LISTS, :attachments, with: ->(list) { list.map(&:strip).compact_blank.uniq })

  validates :name, :subject, presence: true
  validates :namespace, :key, format: {with: WsjrdpTextBlock::NAME_FORMAT, message: :not_a_name}
  validates :key, uniqueness: {scope: :namespace}
  validates :category, format: {with: WsjrdpTextBlock::NAME_FORMAT, message: :not_a_name}, allow_nil: true
  validates :signature_kind, format: {with: SIGNATURE_KIND_FORMAT}, allow_nil: true
  validates :body_kind, inclusion: {in: SUPPORTED_BODY_KINDS}
  validates :recipient_rule, inclusion: {in: RECIPIENT_RULES}
  validate :addresses_valid
  validate :attachments_known
  validate :liquid_syntax

  # "Name <address>" => "address"
  def self.bare_address(text) = text[NAMED_ADDRESS, 1] || text

  def to_s(_format = :default) = name

  def full_name = "#{namespace}/#{key}"

  # The full names of the text blocks the mail renders, with its signature.
  def rendered_names = (liquid_columns.flat_map { |column| WsjrdpTextBlock.names_in(self[column]) } + signature_names).uniq

  # The full names of the text blocks the mail renders but there is no text for.
  def missing_names = WsjrdpTextBlock.missing(rendered_names)

  private

  def signature_names = [signature_kind].compact - [SENDING_PERSON]

  def liquid_columns = [:subject, *BODY_KINDS.fetch(body_kind, [])]

  def liquid_syntax
    liquid_columns.each do |column|
      Wsjrdp::LiquidTemplate.syntax_problems(self[column]).each { |problem| errors.add(column, problem) }
      errors.add(column, :blank) if column != :subject && self[column].blank?
    end
  end

  def addresses_valid
    ADDRESS_LISTS.each { |list| errors.add(list, :no_address) unless self[list].all? { |address| address?(address) } }
    errors.add(:from, :no_address) unless from.nil? || address?(self.class.bare_address(from))
    errors.add(:mail_from, :no_address) unless mail_from.nil? || address?(mail_from)
    errors.add(:sent_mailbox, :no_address) unless [nil, NO_SENT_MAILBOX].include?(sent_mailbox) || address?(sent_mailbox)
  end

  def address?(text) = text.match?(URI::MailTo::EMAIL_REGEXP)

  def attachments_known
    errors.add(:attachments, :inclusion) if (attachments - ATTACHMENTS).any?
  end
end
