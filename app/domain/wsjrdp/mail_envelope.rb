# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# What the server gets by MAIL FROM and RCPT TO. As JSON, it is the Envelope
# object of JMAP (RFC 8621, section 7).
Wsjrdp::MailEnvelope = Data.define(:mail_from, :rcpt_to) do
  # By default, the addresses come from the headers of the mail.
  def self.of(mail, mail_from: nil, rcpt_to: nil)
    new(mail_from: mail_from.presence || mail.smtp_envelope_from, rcpt_to: (rcpt_to.presence || mail.smtp_envelope_to).uniq)
  end

  def self.from_json(values)
    new(mail_from: values.dig("mailFrom", "email"), rcpt_to: values["rcptTo"].pluck("email"))
  end

  def as_json(*)
    {"mailFrom" => jmap_address(mail_from), "rcptTo" => rcpt_to.map { |address| jmap_address(address) }}
  end

  private

  def jmap_address(address) = {"email" => address, "parameters" => nil}
end
