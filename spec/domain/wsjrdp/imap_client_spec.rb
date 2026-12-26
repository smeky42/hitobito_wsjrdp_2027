# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# No connection is made; the account values are made up.
describe Wsjrdp::ImapClient do
  let(:folders) { [] }
  let(:found) { [] }
  let(:imap) do
    instance_double(Net::IMAP, login: nil, examine: nil, append: nil, disconnect: nil, noop: nil, list: folders, search: found)
  end
  let(:eml) { "Date: Mon, 04 Jan 2027 10:00:00 +0100\r\nMessage-ID: <1@example.org>\r\n\r\nHallo" }
  let(:name) { nil }

  subject(:client) { described_class.new(host: "imap.example.org", username: "box", password: "made-up", folder: name) }

  before do
    allow(Net::IMAP).to receive(:new).with("imap.example.org", hash_including(port: 993, ssl: true)).and_return(imap)
  end

  def listed(name, *attributes) = Net::IMAP::MailboxList.new(attributes, "/", name)

  context "with a folder the server marks as Sent" do
    let(:folders) { [listed("INBOX"), listed("Gesendet", :Hasnochildren, :Sent)] }

    it "stores the mail there as read, with its own date", :aggregate_failures do
      client.store_sent(eml)

      expect(imap).to have_received(:login).with("box", "made-up")
      expect(imap).to have_received(:append).with("Gesendet", eml, [:Seen], Time.utc(2027, 1, 4, 9))
    end

    context "when the mail is already there" do
      let(:found) { [7] }

      it "does not store it again", :aggregate_failures do
        client.store_sent(eml)

        expect(imap).to have_received(:search).with(["HEADER", "Message-ID", "1@example.org"])
        expect(imap).not_to have_received(:append)
      end
    end
  end

  context "with a configured folder" do
    let(:name) { "Persönlich" }

    it "checks the encoded folder without writing", :aggregate_failures do
      expect(client.check).to eq("Persönlich")

      expect(imap).to have_received(:examine).with("Pers&APY-nlich")
      expect(imap).not_to have_received(:append)
    end
  end

  it "takes the folder Sent when the server marks none" do
    expect(client.check).to eq("Sent")
  end

  it "keeps the connection for the next mail and opens a new one when the server closed it", :aggregate_failures do
    2.times { client.store_sent(eml) }
    expect(Net::IMAP).to have_received(:new).once

    results = [-> { raise EOFError }, -> { [] }]
    allow(imap).to receive(:search) { results.shift.call }
    client.store_sent(eml)
    expect(Net::IMAP).to have_received(:new).twice
    expect(imap).to have_received(:append).exactly(3).times
  end

  it "raises its own error for a connection problem and disconnects", :aggregate_failures do
    allow(imap).to receive(:login).and_raise(Errno::ECONNRESET)
    allow(imap).to receive(:disconnect).and_raise(IOError)

    expect { client.open }.to raise_error(Wsjrdp::MailConnectionError, /imap.example.org.*ECONNRESET/)
    expect(imap).to have_received(:disconnect).once
  end
end
