# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The account values are made up.
describe Wsjrdp::MailAccount do
  let(:values) { {} }

  subject(:account) do
    described_class.new(Wsjrdp::Credentials::Credential.new(
      kind: Wsjrdp::Credentials::Kinds.load.fetch("mail_account"), account_key: "anmeldung", stage: "test",
      key_fingerprint: Wsjrdp::Credentials::Keys.fingerprint_of("1" * 64),
      values: {"mail_from" => "anmeldung@example.org", "smtp_host" => "smtp.example.org", "smtp_port" => 587, "smtp_security" => "starttls",
               "smtp_username" => "smtp", "smtp_password" => "made-up", "imap_port" => 993, **values}
    ))
  end

  # The session the client would open, not started.
  def smtp_session = Wsjrdp::SmtpClient::Session.new(account.send(:smtp_settings)).send(:build_smtp_session)

  it "requires STARTTLS and has no IMAP client without a host", :aggregate_failures do
    expect(smtp_session).to be_starttls_always
    expect { account.imap_client }.to raise_error(described_class::Error, /no IMAP host/)
  end

  context "with TLS from the start, and IMAP" do
    let(:values) { {"smtp_security" => "tls", "imap_host" => "imap.example.org"} }

    it "opens a TLS session and signs in to IMAP like to SMTP", :aggregate_failures do
      allow(Wsjrdp::ImapClient).to receive(:new)
      account.imap_client

      expect(smtp_session).to be_tls
      expect(Wsjrdp::ImapClient).to have_received(:new)
        .with(host: "imap.example.org", port: 993, username: "smtp", password: "made-up", folder: nil)
    end
  end

  context "with an unknown security" do
    let(:values) { {"smtp_security" => "ssl"} }

    it { expect { account.smtp_client }.to raise_error(described_class::Error, /smtp_security/) }
  end

  it "raises its own error when there is no usable credential" do
    allow(Wsjrdp::Credentials).to receive(:fetch).and_raise(Wsjrdp::Credentials::NoCredentialError, "no usable version")

    expect { described_class.fetch("anmeldung") }.to raise_error(described_class::Error, /no usable version/)
  end
end
