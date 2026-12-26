# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The clients of a mail_account credential.
class Wsjrdp::MailAccount
  class Error < StandardError; end

  SMTP_SECURITIES = %w[starttls tls none].freeze
  # The server may scan the mail before it answers.
  SMTP_TIMEOUTS = {open_timeout: 10, read_timeout: 60}.freeze

  def self.fetch(account_key)
    new(Wsjrdp::Credentials.fetch(:mail_account, account_key))
  rescue Wsjrdp::Credentials::Error => e
    raise Error, e.message
  end

  def initialize(credential)
    @credential = credential
  end

  def mail_from = @credential[:mail_from]

  def smtp_client(transcript: nil) = Wsjrdp::SmtpClient.new(smtp_settings, transcript: transcript)

  def imap_client
    raise Error, "the account has no IMAP host" if @credential[:imap_host].blank?

    Wsjrdp::ImapClient.new(host: @credential[:imap_host], port: @credential[:imap_port],
      username: @credential[:imap_username].presence || @credential[:smtp_username],
      password: @credential.secret(:imap_password).presence || @credential.secret(:smtp_password),
      folder: @credential[:sent_folder])
  end

  private

  def smtp_settings
    {address: @credential[:smtp_host], port: @credential[:smtp_port], domain: mail_from.split("@").last,
     user_name: @credential[:smtp_username], password: @credential.secret(:smtp_password),
     authentication: (@credential[:smtp_username].present? ? :login : nil),
     **smtp_security, **SMTP_TIMEOUTS}.compact
  end

  # Mail reads enable_starttls only when tls is not set at all, not even false.
  def smtp_security
    security = @credential[:smtp_security]
    raise Error, "unknown smtp_security #{security.inspect}" unless SMTP_SECURITIES.include?(security)

    (security == "tls") ? {tls: true} : {enable_starttls: security == "starttls"}
  end
end
