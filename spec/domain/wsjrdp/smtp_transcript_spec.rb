# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp; end
require_relative "../../../app/domain/wsjrdp/smtp_transcript"

describe Wsjrdp::SmtpTranscript do
  def transcript(*lines) = described_class.new.tap { |t| lines.each { |line| t << "#{line}\n" } }.entries.map { |e| [e.kind, e.text] }

  let(:mask) { described_class::MASK }

  it "joins the parts of a line and marks the place of the mail" do
    t = described_class.new
    ["<- ", '"DATA\r\n"', "\n", %(-> "354 Gr\\xC3\\xBC\\xC3\\x9Fe\\r\\n"\n), "writing message from String\n", "wrote 5 bytes\n"].each { |part| t << part }

    expect(t.entries.map { |e| [e.kind, e.text] })
      .to eq([[:client, "DATA"], [:server, "354 Grüße"], [:message, nil], [:info, "wrote 5 bytes"]])
  end

  it "masks AUTH LOGIN until the server ends the sign-in" do
    entries = transcript('<- "AUTH LOGIN\r\n"', '-> "334 VXNlcm5hbWU6\r\n"', '<- "dXNlcg==\r\n"', '-> "334 UGFzc3dvcmQ6\r\n"',
      '<- "c2VjcmV0\r\n"', '-> "235 ok\r\n"', '<- "MAIL FROM:<a@example.org>\r\n"')

    expect(entries.filter_map { |kind, text| text if kind == :client })
      .to eq(["AUTH LOGIN", mask, mask, "MAIL FROM:<a@example.org>"])
  end

  it "masks AUTH PLAIN" do
    expect(transcript('<- "AUTH PLAIN AHVzZXIAc2VjcmV0\r\n"')).to eq([[:client, "AUTH PLAIN #{mask}"]])
  end
end
