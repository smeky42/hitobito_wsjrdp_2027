# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A DATEV personal account (Personenkonto): CREDITOR
# (Kreditor/Lieferant, 7xxxxx-9xxxxx) or DEBITOR (Debitor/Kunde,
# 1xxxxx-6xxxxx); see doc/fin/personal_accounts.md for which column
# comes from which system.
class WsjrdpPersonalAccount < ActiveRecord::Base
  # The first digit of a regular number, by account kind.
  FIRST_DIGITS = {"CREDITOR" => "7-9", "DEBITOR" => "1-6"}.freeze
  # The people that were rejected as the person this account stands for.
  DENIED_PEOPLE_KEY = "denylist_represented_person_candidates"
  BankDetails = Data.define(:account_holder_name, :iban, :bic, :street, :address_second_line, :post_code, :city,
    :country)

  include WsjrdpMasterNumber
  include WsjrdpNumberStatus

  validates :number, presence: true, uniqueness: true
  validate :regular_number_fits_account_kind
  normalizes :aliases, with: ->(aliases) { aliases.map(&:squish).compact_blank.uniq }

  belongs_to :represented_person, class_name: "Person", optional: true,
    inverse_of: :personal_accounts

  # The Moss supplier that owns the number.
  belongs_to :owner, class_name: "MossSupplier", optional: true,
    primary_key: :moss_supplier_uuid, foreign_key: :moss_uuid, inverse_of: :personal_account

  # Bookings whose Konto (account) is this personal account
  # rubocop:disable Rails/HasManyOrHasOneDependent -- deliberately no
  # :dependent option: bookings are independent facts; deleting an account
  # must never touch them (and there is no FK to nullify).
  has_many :bookings, class_name: "DatevBooking", as: :account,
    primary_key: :number, foreign_key: :account_number, inverse_of: :account
  # rubocop:enable Rails/HasManyOrHasOneDependent

  # Bank accounts / wallets that map to this personal account (by
  # number).  dependent: :nullify -- removing a personal account clears
  # the mapping on the fin accounts (there is no FK; the link is
  # polymorphic, by number).
  has_many :fin_accounts, class_name: "WsjrdpFinAccount",
    as: :bookkeeping_account, primary_key: :number,
    foreign_key: :bookkeeping_account_number,
    inverse_of: :bookkeeping_account, dependent: :nullify

  # The accounts that stand for the person, by number.
  scope :representing, ->(person) { where(represented_person_id: person.id).order(:number) }

  # Active numbers whose Moss supplier is active, so payments can go to them.
  scope :payable, -> { active.joins(:owner).merge(MossSupplier.active_in_moss) }

  # Every personal account with its two-sided booking totals as REAL columns:
  #
  #   booking_balance  SUM of DatevBooking.legs' signed_leg_amount for this
  #                    account number, 0 when it has no booking
  #   booking_count    how many bookings touch the account, 0 when none
  #   owner_moss_status  the owner's Moss status (DELETED once removed)
  #
  # Both are computed in ONE derived table aliased back to
  # `wsjrdp_personal_accounts`, so they are ordinary columns of the relation:
  # the Kreditoren page's filter compiles conditions against them
  # (Fin::PersonalAccountsFilterSchema), the table sorts by them, and
  # `.sum(:booking_balance)` / `.sum(:booking_count)` give the footer totals of
  # the FILTERED set. A LEFT JOIN, so an account without bookings still appears.
  #
  # The legs subquery is DatevBooking.legs itself (its UNION of the Konto and
  # Gegenkonto side, each valued from that account's own perspective), never a
  # second copy of that definition -- see DatevBooking.legs for why summing
  # signed_base_amount alone would be wrong.
  scope :with_booking_summary, -> {
    totals = DatevBooking.legs
      .select("leg_account_number, SUM(signed_leg_amount) AS booking_balance, " \
              "COUNT(*) AS booking_count")
      .group(:leg_account_number)
    from(Arel.sql(<<~SQL.squish))
      (SELECT pa.*,
              COALESCE(l.booking_balance, 0) AS booking_balance,
              COALESCE(l.booking_count, 0) AS booking_count,
              #{Fin::NumberStatuses.owner_moss_status_sql("moss_suppliers", "moss_supplier_uuid", "pa")} AS owner_moss_status
         FROM wsjrdp_personal_accounts pa
         LEFT JOIN (#{totals.to_sql}) l ON l.leg_account_number = pa.number)
      AS wsjrdp_personal_accounts
    SQL
  }

  # The Moss supplier that owns the number, unless Moss deleted it.
  def usable_supplier = owner&.then { |supplier| supplier if supplier.usable? }

  def usable_supplier? = !usable_supplier.nil?

  # The bank details of the usable supplier; nil without one.
  def bank_details
    supplier = usable_supplier or return
    BankDetails.new(**BankDetails.members.index_with { |field| supplier.public_send(field) })
  end

  def denied_represented_person_ids = Array(additional_info.to_h[DENIED_PEOPLE_KEY]).map(&:to_i)

  def deny_represented_person!(person_id)
    write_denied_represented_person_ids((denied_represented_person_ids + [person_id.to_i]).uniq)
  end

  def undeny_represented_person!(person_id)
    write_denied_represented_person_ids(denied_represented_person_ids - [person_id.to_i])
  end

  # Links the person only while no person is linked; returns whether it did.
  def link_represented_person!(person_id, link_meta)
    linked = self.class.where(id: id, represented_person_id: nil)
      .update_all(represented_person_id: person_id, represented_person_link_meta: link_meta, updated_at: Time.current)
    reload
    linked == 1
  end

  # Unlinks the person only while it is the one linked; returns whether it did.
  def unlink_represented_person!(person_id)
    unlinked = self.class.where(id: id, represented_person_id: person_id)
      .update_all(represented_person_id: nil, represented_person_link_meta: {}, updated_at: Time.current)
    reload
    unlinked == 1
  end

  def to_s
    "#{number} #{display_short_name}"
  end

  # Linked to the person, or named after them and linked to nobody.
  def stands_for?(person)
    return represented_person_id == person.id if represented_person_id

    Fin::PersonalAccountPersonLinks.named_person_id(name) == person.id
  end

  # One digit more than a ledger account number.
  def self.number_length = WsjrdpLedgerAccount.number_length + 1

  # The pattern of a regular number of an account kind.
  def self.number_format(kind) = /\A[#{FIRST_DIGITS.fetch(kind)}]\d{#{number_length - 1}}\z/

  # A Moss supplier code as a creditor number, nil when it is none.
  def self.number_from(code) = super&.then { |number| number if number_format("CREDITOR").match?(number) }

  def self.number_problem(code)
    super || (creditor_number_problem(trimmed_code(code)) unless number_from(code))
  end

  def self.creditor_number_problem(number)
    if !number.match?(/\A\d+\z/) then "letters"
    elsif number.length != number_length then "length"
    else
      "first_digit"
    end
  end
  private_class_method :creditor_number_problem

  def self.number_rule_values = {length: number_length, first_digits: FIRST_DIGITS.fetch("CREDITOR").tr("-", "–")}

  # Bookings name a personal account where they name a ledger account.
  def self.booked_numbers = WsjrdpLedgerAccount.booked_numbers

  private

  def regular_number_fits_account_kind
    return if number.blank? || WsjrdpMasterNumber.special?(number)
    return if FIRST_DIGITS.key?(account_kind) && self.class.number_format(account_kind).match?(number)

    errors.add(:number, :invalid)
  end

  def write_denied_represented_person_ids(ids)
    info = additional_info.to_h.merge(DENIED_PEOPLE_KEY => ids)
    info.delete(DENIED_PEOPLE_KEY) if ids.empty?
    update!(additional_info: info)
  end
end
