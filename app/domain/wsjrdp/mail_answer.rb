# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# What a mail client says about one mail. accepted: the addresses the server
# took the mail for. refused: a Refusal for each address it did not take.
# reply: the answer of the server to the mail, often with its queue ID.
Wsjrdp::MailAnswer = Data.define(:accepted, :refused, :reply, :error) do
  def self.failed(kind, message, refused: [])
    new(accepted: [], refused: refused, error: self::Error.new(kind: kind, message: message))
  end

  def self.all_refused(refused)
    failed(:refused, refused.map { |refusal| "#{refusal.address}: #{refusal.reply}" }.join("; "), refused: refused)
  end

  def initialize(accepted:, refused: [], reply: nil, error: nil) = super
end

# reply: what the server said, e.g. "550 5.1.1 User unknown".
Wsjrdp::MailAnswer::Refusal = Data.define(:address, :reply) do
  # The server may take the address later.
  def temporary? = reply.start_with?("4")
end

# kind:
# - :connection   no connection or no sign-in; the mail did not go out
# - :refused      the server refused every recipient
# - :rejected     the server refused the sender or the mail
# - :unknown      the connection broke after the text; the mail may be out
# - :imap_connection   no mailbox for the copy, so the mail was not tried
# - :no_recipient, :switched_off   not tried
Wsjrdp::MailAnswer::Error = Data.define(:kind, :message)
