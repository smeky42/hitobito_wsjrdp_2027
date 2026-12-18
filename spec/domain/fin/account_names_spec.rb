# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::AccountNames do
  let!(:ledger) { WsjrdpLedgerAccount.create!(number: "66500", name: "Testaufwand", short_name: "TA") }
  let!(:creditor) do
    WsjrdpPersonalAccount.create!(number: "700001", name: "Test Kreditor", aliases: ["Alter Name"])
  end

  it "finds an alias among the names, short names and aliases of both kinds, regardless of case" do
    record = WsjrdpPersonalAccount.new(number: "700002", aliases: ["testAUFWAND", "ta", "ALTER NAME", "neu"])

    expect(described_class.clashes(record)).to eq(
      "testAUFWAND" => ["Sachkonto 66500 (Bezeichnung)"],
      "ta" => ["Sachkonto 66500 (Kurzname)"],
      "ALTER NAME" => ["Kreditor 700001 (Aliasse)"]
    )
  end

  it "leaves out the aliases being checked, not the record's own name" do
    creditor.aliases = ["Alter Name", "Test Kreditor"]

    expect(described_class.clashes(creditor)).to eq("Test Kreditor" => ["Kreditor 700001 (Name)"])
  end
end
