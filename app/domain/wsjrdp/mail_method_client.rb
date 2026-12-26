# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The app's own delivery method when it is not SMTP, for example :test or
# :sendmail. It knows no refused recipients.
class Wsjrdp::MailMethodClient
  def deliver(eml, from:, to:)
    mail = Mail.new(eml)
    ActionMailer::Base.wrap_delivery_behavior(mail)
    mail.smtp_envelope_from = from
    mail.smtp_envelope_to = to
    mail.deliver!
    Wsjrdp::MailAnswer.new(accepted: to)
  rescue IOError, SystemCallError, Mail::Sendmail::DeliveryError => e
    Wsjrdp::MailAnswer.failed(:rejected, "#{e.class}: #{e.message}")
  end

  def open
  end

  def close
  end
end
