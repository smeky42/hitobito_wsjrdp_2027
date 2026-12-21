# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The number of a master-data row: a regular number is letters and digits
# only; a special number starts with ASCII punctuation.
module WsjrdpMasterNumber
  extend ActiveSupport::Concern

  SPECIAL = /\A[!-\/:-@\[-`{-~]/
  REGULAR = /\A[A-Za-z0-9]+\z/

  included do
    validates :number, format: {with: Regexp.union(REGULAR, SPECIAL)}, allow_blank: true
  end

  class_methods do
    def trimmed_code(code) = code.to_s.gsub(/\A[[:space:]]+|[[:space:]]+\z/, "")

    # The number a Moss code gives in this table, nil when it gives none.
    def number_from(code) = trimmed_code(code).then { |number| number if REGULAR.match?(number) }

    # Why a Moss code gives no number (fin.sync.number_problems), nil when it gives one.
    def number_problem(code)
      number = trimmed_code(code)
      if number.empty? then "blank"
      elsif !REGULAR.match?(number) then "characters"
      end
    end

    # The values of the table's number rule (fin.sync.number_rules).
    def number_rule_values = {}

    # The numbers that stay active in the Moss sync because bookings use them.
    def booked_numbers = Set.new
  end

  def self.special?(number) = SPECIAL.match?(number.to_s)

  def self.regular?(number) = REGULAR.match?(number.to_s)

  # Whether the number can stand in a URL path as it is.
  def number_in_url? = REGULAR.match?(number.to_s)
end
