# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Text as DATEV writes it into a CP1252 export: a character CP1252 has stays,
# any other becomes its base character, else "?".
module Wsjrdp::Cp1252
  # Letters whose base character the Unicode decomposition does not give.
  FALLBACKS = {"Ł" => "L", "ł" => "l", "Đ" => "D", "đ" => "d", "Ø" => "O", "ø" => "o", "Ħ" => "H", "ħ" => "h",
               "Ŧ" => "T", "ŧ" => "t", "ı" => "i", "ẞ" => "SS"}.freeze

  def self.transliterate(text) = text.each_char.map { |char| encodable?(char) ? char : base(char) }.join

  # Whether two texts are the same in CP1252.
  def self.equivalent?(left, right)
    left == right || (!left.nil? && !right.nil? && transliterate(left) == transliterate(right))
  end

  def self.base(char)
    base = char.unicode_normalize(:nfd).gsub(/\p{Mn}/, "")
    encodable?(base) ? base : FALLBACKS.fetch(char, "?")
  end

  def self.encodable?(text)
    text.encode(Encoding::Windows_1252)
    true
  rescue EncodingError
    false
  end
  private_class_method :base, :encodable?
end
