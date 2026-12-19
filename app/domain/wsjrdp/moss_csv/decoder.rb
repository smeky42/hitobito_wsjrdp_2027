# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Bytes to UTF-8 text: a UTF-8 BOM means UTF-8, valid UTF-8 is UTF-8,
# anything else is Windows-1252.
module Wsjrdp::MossCsv::Decoder
  UTF8_BOM = "\xEF\xBB\xBF".b.freeze
  UTF16_BOMS = ["\xFF\xFE".b, "\xFE\xFF".b].freeze

  def self.decode(bytes)
    bytes = bytes.b
    return [utf8(bytes.delete_prefix(UTF8_BOM)), :utf8_bom] if bytes.start_with?(UTF8_BOM)
    raise error("Die Datei ist in UTF-16 kodiert; bitte als UTF-8 speichern.", :utf16) if utf16?(bytes)

    text = bytes.dup.force_encoding(Encoding::UTF_8)
    return [text, :utf8] if text.valid_encoding?

    [cp1252(bytes), :cp1252]
  end

  def self.utf16?(bytes) = UTF16_BOMS.any? { |bom| bytes.start_with?(bom) }

  def self.utf8(bytes)
    text = bytes.force_encoding(Encoding::UTF_8)
    return text if text.valid_encoding?

    raise error("Die Datei beginnt wie UTF-8, enthält aber ungültige Zeichen.", :invalid_utf8)
  end

  def self.cp1252(bytes)
    bytes.force_encoding(Encoding::Windows_1252).encode(Encoding::UTF_8)
  rescue Encoding::UndefinedConversionError => e
    raise error("Die Datei enthält ein Byte (0x#{e.error_char.unpack1("H*").upcase}), " \
      "das weder UTF-8 noch Windows-1252 ist.", :undefined_byte)
  end

  def self.error(message, reason) = Wsjrdp::MossCsv::Error.new(message, reason:)
  private_class_method :utf16?, :utf8, :cp1252, :error
end
