# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp::MailDelivery do
  let(:envelope) { Wsjrdp::MailEnvelope.new(mail_from: "anmeldung@example.org", rcpt_to: %w[anna@example.org cmt@example.org]) }
  let(:eml) { "Message-ID: <1@example.org>\r\nBcc: cmt@example.org\r\n\r\nHallo" }
  let(:message) { Wsjrdp::MailMessage.new(eml_with_bcc: eml, envelope: envelope) }
  let(:answer) { Wsjrdp::MailAnswer.new(accepted: ["anna@example.org"], reply: "250 Ok") }
  let(:client) { instance_double(Wsjrdp::SmtpClient, deliver: answer, open: nil, close: nil) }
  let(:mailbox) { instance_double(Wsjrdp::ImapClient, store_sent: nil, open: nil, close: nil) }

  subject(:delivery) { described_class.new(smtp_client: client, imap_client: mailbox) }

  it "sends by the envelope and stores the copy with its Bcc", :aggregate_failures do
    result = delivery.deliver(message)

    expect(client).to have_received(:deliver).with(message.eml, from: "anmeldung@example.org", to: %w[anna@example.org cmt@example.org])
    expect(mailbox).to have_received(:store_sent).with(message.eml_with_bcc)
    expect(result).to have_attributes(status: :sent, complete?: true, server_reply: "250 Ok", sent_copy: :stored, message_id: "1@example.org")
  end

  it "takes a Mail::Message too and leaves it unchanged", :aggregate_failures do
    mail = Mail.new(from: "info@example.org", to: "anna@example.org", bcc: "cmt@example.org", body: "Hallo")
    mail.smtp_envelope_from = "anmeldung@example.org"

    result = delivery.deliver(mail)

    expect(result.message).to be_a(Wsjrdp::MailMessage)
    expect(result.envelope).to eq(envelope)
    expect(result.eml).to eq(mail.encoded)
    expect(result.message_id).to eq(mail.message_id)
  end

  it "stores no copy without an IMAP client" do
    expect(described_class.new(smtp_client: client).deliver(message).sent_copy).to eq(:none)
  end

  it "counts a mail as sent when only the copy fails" do
    allow(mailbox).to receive(:store_sent).and_raise(Wsjrdp::ImapClient::Error, "no such folder")

    expect(delivery.deliver(message)).to have_attributes(status: :sent, sent_copy: :failed, sent_copy_error: "no such folder")
  end

  it "returns an error of the client and stores no copy", :aggregate_failures do
    {rejected: :failed, unknown: :unknown}.each do |kind, status|
      allow(client).to receive(:deliver).and_return(Wsjrdp::MailAnswer.failed(kind, "550"))

      expect(delivery.deliver(message)).to have_attributes(status: status, error: have_attributes(kind: kind, message: "550"), sent_copy: :none)
    end
    expect(mailbox).not_to have_received(:store_sent)
  end

  it "does not try a mail without recipients, nor any mail while deliveries are off", :aggregate_failures do
    expect(delivery.deliver(message.with(envelope: envelope.with(rcpt_to: []))).error.kind).to eq(:no_recipient)

    allow(ActionMailer::Base).to receive(:perform_deliveries).and_return(false)
    expect(delivery.deliver(message).error.kind).to eq(:switched_off)
    expect(client).not_to have_received(:deliver)
  end

  it "sends nothing without a connection to the mailbox", :aggregate_failures do
    allow(mailbox).to receive(:open).and_raise(Wsjrdp::MailConnectionError, "IMAP down")

    expect(delivery.deliver(message)).to have_attributes(status: :failed, error: have_attributes(kind: :imap_connection))
    expect { |block| described_class.session(smtp_client: client, imap_client: mailbox, &block) }.to raise_error(Wsjrdp::MailConnectionError)
    expect(client).not_to have_received(:deliver)
    expect(client).to have_received(:close)
  end

  it "closes the connections at the end of a session, also after an error", :aggregate_failures do
    expect { described_class.session(smtp_client: client, imap_client: mailbox) { raise "stop" } }.to raise_error("stop")

    expect(client).to have_received(:close)
    expect(mailbox).to have_received(:close)
  end

  it "sends through the app's own mail setup" do
    result = described_class.new(smtp_client: Wsjrdp::BuiltinMailAccount.new.smtp_client).deliver(message)

    expect(ActionMailer::Base.deliveries.map(&:message_id)).to eq([result.message_id])
  end
end
