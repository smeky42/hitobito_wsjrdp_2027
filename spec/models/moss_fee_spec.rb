# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe MossFee do
  let(:fee) do
    described_class.new(fee_type: "FX_FEE", signed_base_amount: -3.21, included_in_transaction: false)
  end

  it "needs a transaction or a bank transaction" do
    expect(fee).not_to be_valid
    fee.moss_bank_transaction = MossBankTransaction.new
    expect(fee).to be_valid
  end

  it "has the transaction of its bank transaction" do
    fee.moss_bank_transaction = MossBankTransaction.new(moss_transaction_id: 1)
    fee.moss_transaction = MossInvoice.new(id: 2)
    expect(fee).not_to be_valid
    fee.moss_transaction = MossInvoice.new(id: 1)
    expect(fee).to be_valid
  end
end
