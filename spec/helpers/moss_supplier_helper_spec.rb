# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe MossSupplierHelper do
  it "shows master data by number and name, other values as they are, and a missing one as unknown" do
    WsjrdpLedgerAccount.find_or_initialize_by(number: "41030").update!(name: "Teilnehmendenbeiträge")

    expect(helper.refund_creditor_value(:ledger_account, "41030")).to include("41030", "Teilnehmendenbeiträge")
    expect(helper.refund_creditor_value(:ledger_account, "49999")).to include("49999")
    expect(helper.refund_creditor_value(:team, "Finance")).to eq("Finance")
    expect(helper.refund_creditor_value(:iban, nil)).to include("nicht bekannt")
  end
end
