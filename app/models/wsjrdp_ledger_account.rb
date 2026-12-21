# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A ledger account (Sachkonto): a unique account number and its
# (optional) name.  Note: `name` may be nil for accounts that have no
# name in the DATEV chart export.
class WsjrdpLedgerAccount < ActiveRecord::Base
  include WsjrdpMasterNumber
  include WsjrdpNumberStatus

  # The Moss expense account that owns the number.
  belongs_to :owner, class_name: "MossExpenseAccount", optional: true,
    primary_key: :moss_expense_account_uuid, foreign_key: :moss_uuid, inverse_of: :ledger_account

  validates :number, presence: true, uniqueness: true
  validate :regular_number_is_no_personal_account_number
  normalizes :aliases, with: ->(aliases) { aliases.map(&:squish).compact_blank.uniq }

  # Length of a ledger account number ("Sachkontenlänge").
  def self.number_length
    length = Integer(Settings.fin.ledger_account_number_length.to_s, 10, exception: false)
    raise ArgumentError, "Settings.fin.ledger_account_number_length must be an integer from 1 to 30" unless length&.between?(1, 30)

    length
  end

  # Whether a regular number has the form of a personal account number.
  def self.personal_account_number?(number) = number.to_s.match?(/\A[1-9]\d{#{number_length}}\z/)

  # A Moss code padded with leading zeros to number_length (Moss and Excel
  # drop them); nil when it is no regular number or a personal account number.
  def self.number_from(code)
    super&.rjust(number_length, "0")&.then { |number| number unless personal_account_number?(number) }
  end

  def self.number_problem(code) = super || ("personal_account_form" unless number_from(code))

  def self.number_rule_values = {length: number_length, personal_length: WsjrdpPersonalAccount.number_length}

  def self.booked_numbers
    (DatevBooking.distinct.pluck(:account_number) + DatevBooking.distinct.pluck(:offsetting_account_number)).to_set
  end

  # Bookings whose Konto (account) is this account
  # rubocop:disable Rails/HasManyOrHasOneDependent -- deliberately no
  # :dependent option: bookings are independent facts; deleting an account
  # must never touch them (and there is no FK to nullify).
  has_many :bookings, class_name: "DatevBooking", as: :account,
    primary_key: :number, foreign_key: :account_number, inverse_of: :account
  # rubocop:enable Rails/HasManyOrHasOneDependent

  # Bank accounts / wallets that map to this ledger account (by
  # number).  dependent: :nullify -- removing a ledger account clears
  # the mapping on the fin accounts (there is no FK; the link is
  # polymorphic, by number).
  has_many :fin_accounts, class_name: "WsjrdpFinAccount",
    as: :bookkeeping_account, primary_key: :number,
    foreign_key: :bookkeeping_account_number,
    inverse_of: :bookkeeping_account, dependent: :nullify

  # Every ledger account with its two-sided booking totals as REAL columns:
  #
  #   booking_sum    SUM of DatevBooking.legs' signed_leg_amount for this
  #                  account number, 0 when it has no booking
  #   booking_count  how many bookings touch the account, 0 when none
  #   owner_moss_status  the owner's Moss status (DELETED once removed)
  #
  # Both are computed in ONE derived table aliased back to
  # `wsjrdp_ledger_accounts`, so they are ordinary columns of the relation: the
  # Sachkonten page's filter compiles conditions against them
  # (Fin::LedgerAccountsFilterSchema), the table sorts by them, and
  # `.sum(:booking_sum)` / `.sum(:booking_count)` give the footer totals of the
  # FILTERED set. A LEFT JOIN, so an account without bookings still appears.
  #
  # The legs subquery is DatevBooking.legs itself (its UNION of the Konto and
  # Gegenkonto side, each valued from that account's own perspective), never a
  # second copy of that definition -- a Sachkonto appears as Gegenkonto as
  # readily as as Konto (the income account almost only on the offsetting side),
  # so summing signed_base_amount alone would be wrong.
  scope :with_booking_summary, -> {
    totals = DatevBooking.legs
      .select("leg_account_number, SUM(signed_leg_amount) AS booking_sum, " \
              "COUNT(*) AS booking_count")
      .group(:leg_account_number)
    from(Arel.sql(<<~SQL.squish))
      (SELECT la.*,
              COALESCE(l.booking_sum, 0) AS booking_sum,
              COALESCE(l.booking_count, 0) AS booking_count,
              #{Fin::NumberStatuses.owner_moss_status_sql("moss_expense_accounts", "moss_expense_account_uuid", "la")} AS owner_moss_status
         FROM wsjrdp_ledger_accounts la
         LEFT JOIN (#{totals.to_sql}) l ON l.leg_account_number = la.number)
      AS wsjrdp_ledger_accounts
    SQL
  }

  def to_s
    "#{number} #{display_short_name}"
  end

  private

  def regular_number_is_no_personal_account_number
    errors.add(:number, :invalid) if self.class.personal_account_number?(number)
  end
end
