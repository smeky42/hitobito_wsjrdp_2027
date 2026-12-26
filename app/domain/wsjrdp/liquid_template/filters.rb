# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "active_support"
require "active_support/number_helper"
require "bigdecimal"
require "liquid"

# The German filters of our templates, named as in the scripts' Jinja templates.
#
# A date is a Date, a Time or a text as YYYY-MM-DD, D.M.YYYY or D.M.YY. An amount
# is a number or a text with a decimal point ("1234.5"). nil and blank texts give
# an empty text. Another date or amount is a Liquid::ArgumentError.
module Wsjrdp::LiquidTemplate::Filters
  MONTH_NAMES_DE = %w[Januar Februar März April Mai Juni Juli August September Oktober November Dezember].freeze
  SHORT_MONTH_NAMES_DE = %w[Jan Feb Mär Apr Mai Jun Jul Aug Sep Okt Nov Dez].freeze
  EURO_OPTIONS = {"zero_cents" => ",—", "space" => "\u00A0"}.freeze
  # Country => [characters kept in front, characters kept at the end, length].
  IBAN_MASKS = {"AT" => [4, 4, 20], "CH" => [4, 4, 21], "DE" => [4, 4, 22], "NL" => [5, 4, 18],
                "IT" => [5, 4, 27]}.freeze

  # A date => "04.01.2027".
  def date_de(value)
    date = filter_date(value)
    date ? date.strftime("%d.%m.%Y") : ""
  end

  # A date or the number of a month, 1 to 12 => "Januar".
  def month_de(value)
    month = filter_month(value)
    month ? MONTH_NAMES_DE[month - 1] : ""
  end

  # A date => "Januar 2027".
  def month_year_de(value)
    date = filter_date(value)
    date ? "#{MONTH_NAMES_DE[date.month - 1]} #{date.year}" : ""
  end

  # A date => "Jan 27".
  def short_month_year_de(value)
    date = filter_date(value)
    date ? "#{SHORT_MONTH_NAMES_DE[date.month - 1]} #{format("%02d", date.year % 100)}" : ""
  end

  # An amount in cents => "1.440,— €". Options: see euro_de.
  def format_cents_as_eur_de(cents, options = {})
    amount = filter_amount(cents)
    amount && euro_de(amount / 100, options)
  end

  # An amount in euros => "1.440,— €". Options: see euro_de.
  def format_eur_as_eur_de(eur, options = {})
    amount = filter_amount(eur)
    amount && euro_de(amount, options)
  end

  # An IBAN as text, with or without spaces => "DE02**************2051".
  # An IBAN of another country or length stays unmasked.
  def format_iban(iban)
    text = iban.to_s.gsub(/[[:space:]]/, "").upcase
    front, back, length = IBAN_MASKS[text[0, 2]]
    return text if front.nil? || text.length != length

    text[0, front] + ("*" * (length - front - back)) + text[-back..]
  end

  # Stops the text with a problem, for a value the template must not go without.
  def raise_runtime_error(message)
    raise Liquid::ArgumentError, message.to_s
  end

  private

  # A date or blank => Date or nil.
  def filter_date(value)
    Wsjrdp::DateInput.parse(value)
  rescue Wsjrdp::DateInput::Invalid => e
    raise Liquid::ArgumentError, e.message
  end

  # A date, the number of a month or blank => 1 to 12 or nil.
  def filter_month(value)
    return value if value.is_a?(Integer) && value.between?(1, 12)
    raise Liquid::ArgumentError, "not a month: #{value.inspect}" if value.is_a?(Integer)

    filter_date(value)&.month
  end

  # An amount or blank => BigDecimal or nil.
  def filter_amount(value)
    return nil if value.nil? || value.to_s.strip.empty?

    amount = BigDecimal(value.to_s.strip)
    raise ArgumentError unless amount.finite?

    amount
  rescue ArgumentError, TypeError
    raise Liquid::ArgumentError, "not an amount: #{value.inspect}"
  end

  # A BigDecimal in euros and the named options of the filter:
  # zero_cents replaces ",00" (default ",—"), space stands before the euro sign
  # (default: a no-break space). Both are texts and may be empty: "1.440€".
  def euro_de(eur, options)
    raise Liquid::ArgumentError, "options need a name, such as zero_cents: #{options.inspect}" unless options.is_a?(Hash)

    unknown = options.keys - EURO_OPTIONS.keys
    raise Liquid::ArgumentError, "unknown option #{unknown.join(", ")}" if unknown.any?

    options = EURO_OPTIONS.merge(options)
    raise Liquid::ArgumentError, "options must be texts: #{options.inspect}" unless options.values.all?(String)

    zero_cents, space = options.values_at("zero_cents", "space")
    number = ActiveSupport::NumberHelper.number_to_rounded(eur, precision: 2, delimiter: ".", separator: ",")
    "#{number.sub(/,00\z/) { zero_cents }}#{space}€"
  end
end
