# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The dialogue of one SMTP session, collected from the debug output of
# Net::SMTP. The sign-in data are masked. The mail itself is one entry of the
# kind :message without text.
class Wsjrdp::SmtpTranscript
  Entry = Data.define(:kind, :text)

  MASK = "••••••••"
  CLIENT = "<- "
  SERVER = "-> "
  AUTH = /\AAUTH\s+\S+/i
  AUTH_CONTINUES = "334"

  attr_reader :entries

  def initialize
    @entries = []
    @buffer = +""
    @signing_in = false
  end

  # Net::SMTP writes parts of lines.
  def <<(output)
    @buffer << output
    while (line = @buffer.slice!(/\A.*\n/))
      add(line.chomp)
    end
    self
  end

  private

  def add(line)
    if line.start_with?(CLIENT) then add_client(plain(line.delete_prefix(CLIENT)))
    elsif line.start_with?(SERVER) then add_server(plain(line.delete_prefix(SERVER)))
    elsif line.start_with?("writing message") then entries << Entry.new(kind: :message, text: nil)
    else
      entries << Entry.new(kind: :info, text: line)
    end
  end

  def add_client(text)
    if text.match?(AUTH)
      @signing_in = true
      text = text.sub(/\A(AUTH\s+\S+).*\z/im) { ($1 == text) ? text : "#{$1} #{MASK}" }
    elsif @signing_in
      text = MASK
    end
    entries << Entry.new(kind: :client, text: text)
  end

  def add_server(text)
    @signing_in &&= text.start_with?(AUTH_CONTINUES)
    entries << Entry.new(kind: :server, text: text)
  end

  # Net::SMTP writes each text as String#dump.
  def plain(dumped)
    dumped.undump.dup.force_encoding(Encoding::UTF_8).scrub.chomp
  rescue RuntimeError
    "(unreadable)"
  end
end
