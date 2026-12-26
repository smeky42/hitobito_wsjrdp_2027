# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp::MailMessage do
  def build(**values) = described_class.build(from: "Kontingent <info@example.org>", to: "anna@example.org", subject: "Abmeldung – Anna", body: "x", **values)

  it "builds a plain-text mail that survives the encoding", :aggregate_failures do
    message = build(body: "Schöne Grüße\r\nhttps://example.org/?id=2027")
    read = Mail.new(message.eml)

    expect(read).to have_attributes(mime_type: "text/plain", subject: "Abmeldung – Anna", message_id: end_with("@example.org"))
    expect(read.decoded.lines(chomp: true)).to eq(["Schöne Grüße", "https://example.org/?id=2027"])
    expect(message.eml).not_to include("=0D")
  end

  it "adds attachments and names them by RFC 2231 when the name is not plain", :aggregate_failures do
    names = ["Bestätigung \"Jörg\" (50%).pdf", "WSJ27 Abmeldung.pdf"]
    eml = build(attachments: names.map { |name| described_class::Attachment.new(filename: name, content: "%PDF", mime_type: "application/pdf") }).eml

    expect(eml).to include("filename*=utf-8''Best%C3%A4tigung%20%22J%C3%B6rg%22%20%2850%25%29.pdf", 'filename="WSJ27 Abmeldung.pdf"')
    expect(Mail.new(eml).attachments.map(&:filename)).to eq(names)
    expect(Mail.new(eml).text_part.decoded).to eq("x")
  end

  it "has the mail with and without the Bcc, and all recipients in the envelope", :aggregate_failures do
    hidden = Array.new(5) { |i| "hidden-recipient-#{i}@example.org" }
    message = build(bcc: hidden, body: "Bcc: a line of the text", mail_from: "anmeldung@example.org")

    expect(Mail.new(message.eml_with_bcc).bcc).to eq(hidden)
    expect(message.eml).not_to include("hidden")
    expect(message.eml).to include("Bcc: a line of the text")
    expect(message.envelope.as_json).to eq("mailFrom" => {"email" => "anmeldung@example.org", "parameters" => nil},
      "rcptTo" => ["anna@example.org", *hidden].map { |email| {"email" => email, "parameters" => nil} })
  end

  it "survives being stored as JSON", :aggregate_failures do
    message = build(body: "Schöne Grüße", bcc: "cmt@example.org", rcpt_to: ["only@example.org"])

    expect(described_class.from_json(JSON.parse(message.to_json))).to eq(message)
    expect(message.envelope).to have_attributes(mail_from: "info@example.org", rcpt_to: ["only@example.org"])
    expect(message.message_id).to eq(Mail.new(message.eml).message_id)
  end
end
