# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "net/imap"

# Stores sent mails in the Sent folder of a mailbox, over one IMAP connection
# with TLS. It stays open until close.
class Wsjrdp::ImapClient
  class Error < StandardError; end

  ERRORS = [Net::IMAP::Error, Timeout::Error, IOError, SocketError, SystemCallError, OpenSSL::SSL::SSLError].freeze
  OPEN_TIMEOUT = 10
  # Net::IMAP has no read timeout of its own.
  TOTAL_TIMEOUT = 30
  FALLBACK_NAME = "Sent"

  # folder: its name as plain text; without it, the folder the server marks as Sent.
  def initialize(host:, username:, password:, port: 993, folder: nil)
    @host = host
    @port = port
    @username = username
    @password = password
    @folder = folder
  end

  # Signs in and opens the Sent folder. If the connection is already open, it
  # is checked, and replaced when the server closed it.
  def open
    connected { |imap| imap.noop }
  rescue Error => e
    raise Wsjrdp::MailConnectionError, "IMAP #{@host}: #{e.message}"
  end

  # Stores the mail as read, unless the folder already holds its Message-ID.
  def store_sent(eml)
    mail = Mail.new(eml)
    connected do |imap|
      next if imap.search(["HEADER", "Message-ID", mail.message_id]).any?

      imap.append(@name, eml, [:Seen], mail.date.to_time)
    end
  end

  # Signs in, opens the folder read-only and returns its name.
  def check = connected { Net::IMAP.decode_utf7(@name) }

  def close
    @imap&.disconnect
  rescue *ERRORS
    nil
  ensure
    @imap = nil
  end

  private

  # The server may have closed an open connection, so the block can run twice.
  def connected
    was_open = !@imap.nil?
    Timeout.timeout(TOTAL_TIMEOUT) do
      connect unless was_open
      yield @imap
    end
  rescue *ERRORS => e
    close
    retry if was_open
    raise Error, "#{e.class}: #{e.message}"
  end

  def connect
    @imap = Net::IMAP.new(@host, port: @port, ssl: true, open_timeout: OPEN_TIMEOUT)
    @imap.login(@username, @password)
    @name = encoded_name
    @imap.examine(@name)
  end

  # LIST answers with encoded names; the configured name is plain text.
  def encoded_name
    return Net::IMAP.encode_utf7(@folder) if @folder.present?

    @imap.list("", "*").find { |folder| folder.attr.include?(:Sent) }&.name || FALLBACK_NAME
  end
end
