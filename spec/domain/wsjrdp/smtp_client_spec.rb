# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp::SmtpClient do
  let(:client) { described_class.new({}) }
  let(:smtp) { session }

  before { allow_any_instance_of(described_class::Session).to receive(:open).and_return(smtp) }

  def session
    instance_double(Net::SMTP, mailfrom: nil, rcptto: nil, rset: nil, finish: nil, data: Net::SMTP::Response.parse("250 queued as X\n"))
  end

  def smtp_error(reply, type = Net::SMTPFatalError) = type.new(Net::SMTP::Response.parse("#{reply}\n"))

  def refuse(address, reply) = allow(smtp).to receive(:rcptto).with(address).and_raise(smtp_error(reply))

  def deliver = client.deliver("Subject: x\r\n\r\nx", from: "info@example.org", to: %w[a@example.org b@example.org])

  it "sends to the others when the server refuses one recipient", :aggregate_failures do
    refuse("a@example.org", "450 4.2.1 later")

    expect(answer = deliver).to have_attributes(accepted: ["b@example.org"], reply: "250 queued as X", error: nil)
    expect(answer.refused.first).to have_attributes(address: "a@example.org", reply: "450 4.2.1 later", temporary?: true)
  end

  it "sends nothing when the server refuses all", :aggregate_failures do
    %w[a@example.org b@example.org].each { |address| refuse(address, "550 5.1.1 unknown") }

    expect(answer = deliver).to have_attributes(accepted: [], error: have_attributes(kind: :refused))
    expect(answer.refused.map(&:temporary?)).to eq([false, false])
    expect(smtp).not_to have_received(:data)
  end

  it "tells whether the mail can be out after an error", :aggregate_failures do
    {[:mailfrom, smtp_error("550 no")] => :rejected, [:rcptto, smtp_error("421 closing")] => :connection, [:mailfrom, EOFError.new] => :connection,
     [:data, smtp_error("554 spam")] => :rejected, [:data, Net::ReadTimeout.new] => :unknown}.each do |(step, error), kind|
      broken = session
      allow(broken).to receive(step).and_raise(error)
      allow_any_instance_of(described_class::Session).to receive(:open).and_return(broken)

      expect(deliver).to have_attributes(accepted: [], error: have_attributes(kind: kind))
      expect(broken).to have_received(:finish)
    end
  end

  it "raises its own error when it cannot connect" do
    allow_any_instance_of(described_class::Session).to receive(:open).and_raise(Errno::ECONNREFUSED)

    expect { client.open }.to raise_error(Wsjrdp::MailConnectionError, /ECONNREFUSED/)
  end

  it "keeps the connection for the next mail and opens a new one when the server closed it", :aggregate_failures do
    opened = 0
    allow_any_instance_of(described_class::Session).to receive(:open) { (opened += 1) && smtp }
    2.times { deliver }
    expect(opened).to eq(1)

    allow(smtp).to receive(:rset).and_raise(EOFError)
    expect(deliver.error).to be_nil
    expect(opened).to eq(2)
  end
end
