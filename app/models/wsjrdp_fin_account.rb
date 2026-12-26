# frozen_string_literal: true

#  Copyright (c) 2025 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "iban-tools"

class WsjrdpFinAccount < ActiveRecord::Base
  include I18nEnums
  include WsjrdpNumberHelper

  has_many :camt_transactions,
    foreign_key: "fin_account_id",
    inverse_of: :fin_account,
    class_name: "WsjrdpCamtTransaction",
    dependent: :restrict_with_error

  # The wallet holds EVERY Moss kind (card payments included) of
  # payment/expense.
  has_many :moss_transactions,
    foreign_key: "fin_account_id",
    inverse_of: :fin_account,
    class_name: "MossTransaction",
    dependent: :restrict_with_error

  has_many :moss_bank_transactions,
    foreign_key: "fin_account_id",
    inverse_of: :fin_account,
    dependent: :restrict_with_error

  # The wallet STATEMENT is a list of bookings, not of payments: the booking is
  # the row the FIN views act on (it carries the contribution subject, the
  # accounting-entry link and the deny list) and the only one with a route of
  # its own. Summing them gives the same balance as summing the payments.
  has_many :moss_bookings, through: :moss_transactions, source: :bookings

  # The bookkeeping account this bank account / wallet maps to,
  # referenced by its `number` (not id). Polymorphic to allow pointing
  # at any account class.
  belongs_to :bookkeeping_account,
    polymorphic: true,
    primary_key: :number,
    foreign_key: :bookkeeping_account_number,
    optional: true

  # The account product, one level only. The order of the list is also the
  # rank used by .display_order for accounts without a manual position. The
  # labels live in the locale (activerecord.attributes.wsjrdp_fin_account.
  # account_products).
  ACCOUNT_PRODUCTS = %w[giro overnight notice fixed_term wallet cash unknown].freeze

  i18n_enum :account_product, ACCOUNT_PRODUCTS

  def account_product_input_field_options = {input_field_type: :i18n_enum}

  validates :position, numericality: {only_integer: true}, allow_nil: true

  # IBAN and BIC without spaces and upper case, as the SEPA files write them and
  # as a person's bank account stores them (Person::BankAccountController); a
  # blank one is nil. Normalized on assignment, so a stored value only changes
  # once it is assigned again.
  normalizes :iban, :top_up_iban, :servicer_bic, :top_up_bic,
    with: ->(value) { value.gsub(/\s+/, "").upcase.presence }

  validate :validate_iban_formats

  def validate_iban_formats
    %i[iban top_up_iban].each do |attr|
      value = public_send(attr)
      next if value.blank? || IBANTools::IBAN.valid?(value)

      errors.add(attr, I18n.t("people.finance_fields.invalid_iban"))
    end
  end

  # The order of the accounts wherever they are listed (Konten list, overview
  # card): closed accounts last, then the manual position (accounts without
  # one after those with one), then the account product in the order of
  # ACCOUNT_PRODUCTS, then the bookkeeping account number, then the id.
  scope :display_order, -> {
    product_rank = Arel.sql(sanitize_sql_array([
      "array_position(ARRAY[?]::varchar[], wsjrdp_fin_accounts.account_product)", ACCOUNT_PRODUCTS
    ]))
    order(Arel.sql("(wsjrdp_fin_accounts.status = 'closed') ASC"))
      .order(Arel.sql("wsjrdp_fin_accounts.position ASC NULLS LAST"))
      .order(product_rank)
      .order(Arel.sql("wsjrdp_fin_accounts.bookkeeping_account_number ASC NULLS LAST"))
      .order(:id)
  }

  # The accounts with a tab of their own under "Konten" (Sheet::Fin::Accounts),
  # in display order: visibility `visible`, or `auto` while the account is
  # active; `hidden` never. The same rule as the Sachkonten list
  # (Fin::LedgerAccountsController#visible_ledger_accounts).
  scope :tab_visible, -> {
    display_order.where(deleted_at: nil)
      .where("wsjrdp_fin_accounts.visibility = 'visible' OR " \
             "(wsjrdp_fin_accounts.visibility = 'auto' AND wsjrdp_fin_accounts.status = 'active')")
  }

  MOSS_WALLET_TYPE = "MossBalanceMovement"

  scope :moss_wallets, -> { where(transaction_type: MOSS_WALLET_TYPE, deleted_at: nil) }
  scope :in_moss, -> { where.not(moss_bank_account_uuid: nil).where(moss_removed_at: nil, deleted_at: nil) }

  eur_attribute :opening_balance_eur, cents_attr: :opening_balance_cents
  eur_attribute :closing_balance_eur, cents_attr: :closing_balance_cents

  # `transaction_type` is the stored discriminator of the account; its value is
  # still the pre-unification class name, so it is treated as an opaque marker
  # for "this is the Moss wallet".
  def transactions
    if transaction_type == MOSS_WALLET_TYPE
      moss_bookings
    else
      camt_transactions
    end
  end

  # The status' German label, the stored value if there is none; the form's
  # read-only rendering picks a <attr>_display up by itself.
  def status_display
    I18n.t("activerecord.attributes.wsjrdp_fin_account.statuses.#{status}", default: status)
  end

  # The top-up fields say how to pay into an account without a usable IBAN of its
  # own (a wallet, a non-SEPA account); with an IBAN they do not apply.
  def top_up_applicable? = iban.blank?

  def to_s
    if account_identification.present?
      "#{short_name} / #{account_identification}"
    else
      short_name
    end
  end

  def closing_balance_cents
    # A statement row is either a camt transaction (bank accounts) or
    # a Moss booking (the wallet). Both expose the signed EUR amount
    # as `amount_eur`, so one sum covers both; the account's own
    # balance is kept in integer cents (hitobito heritage), hence the
    # conversion at this edge.
    @closing_balance_cents ||=
      opening_balance_cents + (transactions.sum(&:amount_eur) * 100).round
  end
end
