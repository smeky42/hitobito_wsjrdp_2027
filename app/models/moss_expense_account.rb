# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# An expense account in Moss (API /v1/expense-accounts). It may own the
# number of a ledger account.
class MossExpenseAccount < ActiveRecord::Base
  include MossSyncedRecord

  validates :moss_expense_account_uuid, presence: true, uniqueness: true

  # rubocop:disable Rails/HasManyOrHasOneDependent -- references may dangle
  has_one :ledger_account, class_name: "WsjrdpLedgerAccount",
    primary_key: :moss_expense_account_uuid, foreign_key: :moss_uuid, inverse_of: :owner
  has_many :default_suppliers, class_name: "MossSupplier",
    primary_key: :moss_expense_account_uuid, foreign_key: :default_expense_account_uuid,
    inverse_of: :default_expense_account
  # rubocop:enable Rails/HasManyOrHasOneDependent

  def to_s = [code, name].compact_blank.join(" ").presence || moss_expense_account_uuid
end
