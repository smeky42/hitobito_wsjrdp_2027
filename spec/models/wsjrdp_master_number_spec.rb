# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe WsjrdpMasterNumber do
  def stored?(number)
    WsjrdpCostCenter.transaction(requires_new: true) do
      WsjrdpCostCenter.insert_all!([{number: number, name: "Test"}])
      raise ActiveRecord::Rollback
    end
    true
  rescue ActiveRecord::StatementInvalid
    false
  end

  it "takes a special number by its first character, in the database as in the model" do
    punctuation = (33..126).map(&:chr).grep(/[^A-Za-z0-9]/)
    firsts = punctuation + [" ", "a", "Z", "0", "9", "é", "\t"]

    aggregate_failures do
      expect(firsts.select { |first| stored?("#{first}x y") }).to eq(punctuation)
      expect(firsts.select { |first| WsjrdpCostCenter.new(number: "#{first}x y", name: "Test").valid? }).to eq(punctuation)
      expect(stored?("A1b2C3d4E5f6")).to be(true)
    end
  end

  it "keeps personal account numbers apart by kind and out of the ledger accounts, and reads Moss codes by table" do
    spaced = "\u00a0 1200\u3000"

    aggregate_failures do
      expect(WsjrdpLedgerAccount.new(number: "0A12x").valid?).to be(true)
      expect(WsjrdpLedgerAccount.new(number: "700001").valid?).to be(false)
      expect(WsjrdpPersonalAccount.new(number: "700001", account_kind: "CREDITOR").valid?).to be(true)
      expect(WsjrdpPersonalAccount.new(number: "700001", account_kind: "DEBITOR").valid?).to be(false)
      expect(["A-1", "A1"].map { |code| WsjrdpCostCenter.number_from(code) }).to eq([nil, "A1"])
      expect(["12a", "6-600", "123456", spaced].map { |code| WsjrdpLedgerAccount.number_from(code) }).to eq(["0012a", nil, nil, "01200"])
      expect([spaced, "\u2003700001", "100001"].map { |code| WsjrdpPersonalAccount.number_from(code) }).to eq([nil, "700001", nil])
    end
  end
end
