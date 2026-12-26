# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Sends mails with the clients it gets.
#
#   Wsjrdp::MailDelivery.session(smtp_client: account.smtp_client, imap_client: account.imap_client) do |delivery|
#     delivery.deliver(message)
#   end
class Wsjrdp::MailDelivery
  # accepted, refused, server_reply and error: see Wsjrdp::MailAnswer.
  # sent_at: nil when the mail did not go out for sure.
  # sent_copy: :stored, :none or :failed, then with sent_copy_error.
  Result = Data.define(:message, :sent_at, :accepted, :refused, :server_reply, :error, :sent_copy, :sent_copy_error) do
    delegate :message_id, :eml, :eml_with_bcc, :envelope, to: :message

    # :sent, :failed or :unknown
    def status
      return :sent unless error

      (error.kind == :unknown) ? :unknown : :failed
    end

    def sent? = status == :sent

    def complete? = sent? && refused.empty?
  end

  # Opens the connections first, so without one of them no mail goes out: raises
  # Wsjrdp::MailConnectionError. Closes them at the end, also after an error.
  def self.session(smtp_client:, imap_client: nil)
    imap_client&.open
    smtp_client.open
    yield new(smtp_client: smtp_client, imap_client: imap_client)
  ensure
    smtp_client.close
    imap_client&.close
  end

  # smtp_client: answers deliver(eml, from:, to:) with a Wsjrdp::MailAnswer.
  # imap_client: a Wsjrdp::ImapClient for the copy, nil for no copy.
  def initialize(smtp_client:, imap_client: nil)
    @smtp_client = smtp_client
    @imap_client = imap_client
  end

  # message: a Wsjrdp::MailMessage or a Mail::Message. Returns a Result, also
  # when the mail did not go out.
  def deliver(message)
    message = Wsjrdp::MailMessage.of(message) if message.is_a?(Mail::Message)
    answer = answer_for(message)
    sent_at = Time.current unless answer.error
    sent_copy, sent_copy_error = answer.error ? [:none, nil] : store_copy(message)
    Result.new(message: message, sent_at: sent_at, accepted: answer.accepted, refused: answer.refused, server_reply: answer.reply,
      error: answer.error, sent_copy: sent_copy, sent_copy_error: sent_copy_error)
  end

  private

  def answer_for(message)
    return Wsjrdp::MailAnswer.failed(:switched_off, "the app's mail deliveries are switched off") unless ActionMailer::Base.perform_deliveries
    return Wsjrdp::MailAnswer.failed(:no_recipient, "the mail has no recipient") if message.envelope.rcpt_to.empty?

    @imap_client&.open
    @smtp_client.deliver(message.eml, from: message.envelope.mail_from, to: message.envelope.rcpt_to)
  rescue Wsjrdp::MailConnectionError => e
    Wsjrdp::MailAnswer.failed(:imap_connection, e.message)
  end

  # The mail is out by now, so an error here must not look like a failed mail.
  def store_copy(message)
    return [:none, nil] unless @imap_client

    @imap_client.store_sent(message.eml_with_bcc)
    [:stored, nil]
  rescue Wsjrdp::ImapClient::Error => e
    Rails.logger.warn("Wsjrdp::MailDelivery: no Sent copy: #{e.message}")
    [:failed, e.message]
  end
end
