# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Sends mails over one SMTP connection. It stays open until close. Not for several threads at once.
class Wsjrdp::SmtpClient
  class Session < Mail::SMTP
    def open(transcript)
      smtp = build_smtp_session
      smtp.set_debug_output(transcript) if transcript
      smtp.start(settings[:domain], settings[:user_name], settings[:password], settings[:authentication])
    end
  end

  ERRORS = [Net::SMTPError, Net::OpenTimeout, Net::ReadTimeout, IOError, SocketError,
    SystemCallError, OpenSSL::SSL::SSLError].freeze
  SERVICE_CLOSING = "421"

  # settings: those of Mail::SMTP. transcript collects the SMTP dialogue.
  def initialize(settings, transcript: nil)
    @settings = settings
    @transcript = transcript
  end

  # Connects and signs in. If the connection is already open, it is checked, and
  # replaced when the server closed it.
  def open
    connection
    nil
  rescue *ERRORS => e
    drop
    raise Wsjrdp::MailConnectionError, "SMTP #{@settings[:address]}: #{e.class}: #{e.message.strip}"
  end

  # Returns a Wsjrdp::MailAnswer, also for an error. The recipients the server
  # does not refuse get the mail.
  def deliver(eml, from:, to:)
    stage = :connect
    smtp = connection
    stage = :envelope
    smtp.mailfrom(from)
    accepted, refused = offer_recipients(smtp, to)
    return Wsjrdp::MailAnswer.all_refused(refused) if accepted.empty?

    stage = :data
    reply = smtp.data(eml).string.strip
    Wsjrdp::MailAnswer.new(accepted: accepted, refused: refused, reply: reply)
  rescue *ERRORS => e
    drop
    Wsjrdp::MailAnswer.failed(error_kind(e, stage), "#{e.class}: #{e.message.strip}", refused: refused || [])
  end

  def close
    @smtp&.finish
  rescue *ERRORS
    nil
  ensure
    @smtp = nil
  end

  private

  # RSET shows whether the server still keeps an open connection.
  def connection
    @smtp&.rset
    @smtp ||= Session.new(@settings).open(@transcript)
  rescue *ERRORS
    raise unless @smtp

    drop
    retry
  end

  # After an error, Net::SMTP can answer later commands itself with a success.
  # So the connection must not be used again.
  def drop
    close
  end

  def offer_recipients(smtp, addresses)
    refused = []
    addresses.each do |address|
      smtp.rcptto(address)
    rescue Net::SMTPError => e
      raise if e.message.start_with?(SERVICE_CLOSING)

      refused << Wsjrdp::MailAnswer::Refusal.new(address: address, reply: e.message.strip)
    end
    [addresses - refused.map(&:address), refused]
  end

  def error_kind(error, stage)
    return :connection if stage == :connect || error.message.start_with?(SERVICE_CLOSING)
    return :rejected if error.is_a?(Net::SMTPError)

    (stage == :data) ? :unknown : :connection
  end
end
