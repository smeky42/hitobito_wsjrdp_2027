# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The app's own mail setup, used like a Wsjrdp::MailAccount. It has no mailbox.
class Wsjrdp::BuiltinMailAccount
  # The mail decides: MAIL FROM is its From address.
  def mail_from = nil

  def smtp_client(transcript: nil)
    return Wsjrdp::MailMethodClient.new unless ActionMailer::Base.delivery_method == :smtp

    Wsjrdp::SmtpClient.new(ActionMailer::Base.smtp_settings, transcript: transcript)
  end
end
