# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A supplier in Moss (API /v1/suppliers). It may own the number of a
# personal account. Its defaults point at other Moss records by UUID and
# may dangle.
class MossSupplier < ActiveRecord::Base
  include MossSyncedRecord

  STATUS_ACTIVE = "ACTIVE"
  STATUS_DELETED = "DELETED"

  validates :moss_supplier_uuid, presence: true, uniqueness: true

  # rubocop:disable Rails/HasManyOrHasOneDependent -- the number stays when its owner goes
  has_one :personal_account, class_name: "WsjrdpPersonalAccount",
    primary_key: :moss_supplier_uuid, foreign_key: :moss_uuid, inverse_of: :owner
  # rubocop:enable Rails/HasManyOrHasOneDependent

  belongs_to :default_team, class_name: "MossTeam", optional: true,
    primary_key: :moss_team_uuid, foreign_key: :default_team_uuid, inverse_of: :default_suppliers
  belongs_to :default_expense_account, class_name: "MossExpenseAccount", optional: true,
    primary_key: :moss_expense_account_uuid, foreign_key: :default_expense_account_uuid, inverse_of: :default_suppliers
  belongs_to :default_cost_center, class_name: "MossDimensionItem", optional: true,
    primary_key: :moss_dimension_item_uuid, foreign_key: :default_cost_center_uuid, inverse_of: false
  belongs_to :default_cost_carrier, class_name: "MossDimensionItem", optional: true,
    primary_key: :moss_dimension_item_uuid, foreign_key: :default_cost_carrier_uuid, inverse_of: false
  belongs_to :default_payment_term, class_name: "MossPaymentTerm", optional: true,
    primary_key: :moss_payment_term_uuid, foreign_key: :default_payment_term_uuid, inverse_of: :suppliers
  belongs_to :default_vat_rate, class_name: "MossTaxRate", optional: true,
    primary_key: :moss_tax_rate_uuid, foreign_key: :default_vat_rate_uuid, inverse_of: :suppliers

  scope :active_in_moss, -> { in_moss.where(moss_status: STATUS_ACTIVE) }

  # Neither deleted nor removed in Moss.
  def usable? = !removed_from_moss? && moss_status != STATUS_DELETED

  # The numbers of the defaults, through the records that own them.
  def default_ledger_account_number = default_expense_account&.ledger_account&.number

  def default_cost_center_number = default_cost_center&.cost_center&.number

  def default_sphere_number = default_cost_carrier&.sphere&.number

  def default_team_name = default_team&.name

  def to_s = [code, name].compact_blank.join(" ").presence || moss_supplier_uuid
end
