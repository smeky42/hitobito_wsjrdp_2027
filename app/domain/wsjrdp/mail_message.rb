# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A finished mail with all that is needed to send it, now or later:
# eml_with_bcc, the mail as it goes into the Sent folder, and its envelope.
Wsjrdp::MailMessage = Data.define(:eml_with_bcc, :envelope) do
  # A plain-text mail with attachments. mail_from and rcpt_to are for the
  # envelope alone; by default they come from the headers.
  def self.build(from:, to:, subject:, body:, cc: [], bcc: [], reply_to: [], attachments: [], sent_at: Time.current, mail_from: nil, rcpt_to: nil)
    mail = Mail.new
    mail.charset = "UTF-8"
    mail.from = from
    mail.to = Array(to)
    mail.cc = Array(cc).presence
    mail.bcc = Array(bcc).presence
    mail.reply_to = Array(reply_to).presence
    mail.subject = subject
    mail.date = sent_at
    mail.message_id = "<#{SecureRandom.uuid}@#{mail.from_addrs.first.to_s.split("@").last}>"
    add_text(mail, body, attachments.any?)
    attachments.each do |attachment|
      mail.attachments[attachment.filename] = {mime_type: attachment.mime_type, content: attachment.content,
                                               content_disposition: content_disposition(attachment.filename)}
    end
    of(mail, mail_from: mail_from, rcpt_to: rcpt_to)
  end

  # For any Mail::Message.
  def self.of(mail, mail_from: nil, rcpt_to: nil)
    mail[:bcc]&.include_in_headers = true
    new(eml_with_bcc: mail.encoded, envelope: Wsjrdp::MailEnvelope.of(mail, mail_from: mail_from, rcpt_to: rcpt_to))
  ensure
    mail[:bcc]&.include_in_headers = false
  end

  # Reads what as_json gave.
  def self.from_json(values)
    values = values.stringify_keys
    new(eml_with_bcc: values["eml_with_bcc"], envelope: Wsjrdp::MailEnvelope.from_json(values["envelope"]))
  end

  # Mail chooses the transfer encoding. If it is set here, Mail takes the text
  # for encoded and decodes it first: "?id=2027" loses its "=20".
  def self.add_text(mail, text, with_attachments)
    part = with_attachments ? Mail::Part.new : mail
    part.content_type = "text/plain; charset=UTF-8"
    part.body = text
    mail.add_part(part) if with_attachments
  end

  # Mail writes other names as an encoded word, which RFC 2047 does not allow in
  # a parameter. RFC 2231 has this form for them.
  def self.content_disposition(filename)
    return %(attachment; filename="#{filename}") if filename.match?(self::PLAIN_FILENAME)

    "attachment; filename*=utf-8''#{ERB::Util.url_encode(filename)}"
  end

  private_class_method :add_text, :content_disposition

  # The mail as the server gets it, without its Bcc line.
  def eml
    header, separator, body = eml_with_bcc.partition("\r\n\r\n")
    "#{header}\r\n".sub(self.class::BCC_LINES, "").chomp + separator + body
  end

  def message_id = Mail.new(eml_with_bcc.partition("\r\n\r\n").first).message_id

  def as_json(*) = {"eml_with_bcc" => eml_with_bcc, "envelope" => envelope.as_json}
end

Wsjrdp::MailMessage::Attachment = Data.define(:filename, :content, :mime_type)
Wsjrdp::MailMessage::PLAIN_FILENAME = /\A[A-Za-z0-9 ._()-]+\z/
Wsjrdp::MailMessage::BCC_LINES = /^Bcc:.*\r\n(?:[ \t].*\r\n)*/i
