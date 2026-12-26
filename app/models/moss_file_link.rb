# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# An owner of a Moss file: a transaction, or one expense of a reimbursement.
class MossFileLink < ActiveRecord::Base
  include MossSyncedRecord

  belongs_to :moss_file, inverse_of: :links
  belongs_to :moss_transaction, inverse_of: :file_links
  belongs_to :moss_expense, optional: true, inverse_of: :file_links

  validate :expense_belongs_to_transaction

  private

  def expense_belongs_to_transaction
    return if moss_expense.nil? || moss_expense.moss_transaction_id == moss_transaction_id

    errors.add(:moss_expense, :invalid)
  end
end
