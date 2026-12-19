# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "csv"

# Reads a CSV export of Moss: its encoding, delimiter, kind and rows.
module Wsjrdp::MossCsv
  DELIMITERS = [",", ";", "\t"].freeze

  # The file cannot be read. The message is German, for the finance team.
  class Error < StandardError
    attr_reader :reason

    def initialize(message, reason:)
      @reason = reason
      super(message)
    end
  end

  # rows: one hash per data line, keyed by the kind's field names, only the
  # fields found in the header. kind is nil for an unknown file; it then has
  # no rows, but row_count still counts its data lines.
  Result = Data.define(:filename, :kind, :encoding, :delimiter, :fields, :rows, :row_count,
    :ignored_columns, :duplicate_columns) do
    def known? = !kind.nil?
  end

  def self.read(bytes, filename: nil)
    text, encoding = Decoder.decode(bytes)
    raise Error.new("Die Datei enthält keine Kopfzeile.", reason: :empty) if text.strip.empty?

    delimiter = delimiter_of(text)
    header, *lines = data_lines(text, delimiter)
    raise Error.new("Die Datei enthält keine Kopfzeile.", reason: :empty) unless header

    build_result(filename, encoding, delimiter, header.map { |title| title.to_s.strip }, lines)
  end

  def self.build_result(filename, encoding, delimiter, titles, lines)
    kind = Kinds.detect(titles)
    columns = Columns.new(titles, kind)
    Result.new(filename:, kind: kind&.key, encoding:, delimiter:, fields: columns.fields,
      rows: kind ? lines.map { |line| columns.row(line) } : [], row_count: lines.size,
      ignored_columns: columns.ignored, duplicate_columns: columns.duplicates)
  end

  # The most frequent delimiter in the header line, counted outside quotes.
  def self.delimiter_of(text)
    counts = DELIMITERS.to_h { |delimiter| [delimiter, 0] }
    quoted = false
    text.sub(/\A(?:[ \t]*\r?\n)+/, "").each_char do |char|
      break if !quoted && (char == "\n" || char == "\r")

      quoted = !quoted if char == '"'
      counts[char] += 1 if !quoted && counts.key?(char)
    end
    best = counts.values.max
    winners = counts.select { |_, count| count == best }.keys
    return winners.first if best.positive? && winners.one?

    raise Error.new("Das Trennzeichen der Kopfzeile ist nicht eindeutig (Komma, Semikolon oder Tab).",
      reason: :delimiter)
  end

  def self.data_lines(text, delimiter)
    lines = CSV.parse(text.gsub(/\r\n?/, "\n"), col_sep: delimiter, row_sep: "\n")
    lines.reject { |line| line.all? { |value| value.to_s.strip.empty? } }
  rescue CSV::MalformedCSVError => e
    raise Error.new("Die Datei ist kein gültiges CSV (Zeile #{e.line_number}).", reason: :malformed)
  end
  private_class_method :build_result, :delimiter_of, :data_lines
end
