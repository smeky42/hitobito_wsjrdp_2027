# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# Why a Moss code gives no number, and the rule of each table.
describe "the number rules of the master-data tables" do
  it "says why a code gives no number" do
    aggregate_failures do
      expect(WsjrdpCostCenter.number_problem(" ")).to eq("blank")
      expect(WsjrdpCostCenter.number_problem("A-1")).to eq("characters")
      expect(WsjrdpCostCenter.number_problem("A1")).to be_nil
      expect(WsjrdpLedgerAccount.number_problem("700043")).to eq("personal_account_form")
      expect(WsjrdpPersonalAccount.number_problem("AB12")).to eq("letters")
      expect(WsjrdpPersonalAccount.number_problem("7001")).to eq("length")
      expect(WsjrdpPersonalAccount.number_problem("100043")).to eq("first_digit")
    end
  end

  it "names the rule of a table with its settings" do
    length = WsjrdpLedgerAccount.number_length
    aggregate_failures do
      expect(Wsjrdp::Sync::MossApi::Suppliers.number_rule).to include((length + 1).to_s, "7–9")
      expect(Wsjrdp::Sync::MossApi::LedgerAccounts.number_rule).to include(length.to_s)
      expect(Wsjrdp::Sync::MossApi::Spheres.number_rule).to eq(I18n.t("fin.sync.number_rules.wsjrdp_sphere"))
    end
  end
end
