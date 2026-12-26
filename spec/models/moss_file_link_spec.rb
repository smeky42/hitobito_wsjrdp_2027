# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe MossFileLink do
  it "accepts only an expense of its own transaction" do
    transaction = MossReimbursement.new(id: 1)
    link = described_class.new(moss_file: MossFile.new, moss_transaction: transaction)

    link.moss_expense = MossReimbursementExpense.new(moss_transaction_id: 1)
    expect(link).to be_valid
    link.moss_expense = MossReimbursementExpense.new(moss_transaction_id: 2)
    expect(link).not_to be_valid
  end
end
