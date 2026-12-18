# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe "The aliases of an account" do
  it "stay trimmed, without blanks and repeats" do
    account = WsjrdpLedgerAccount.new(aliases: [" Alt  Name ", "", "Alt Name", "Zweit"])

    expect(account.aliases).to eq(["Alt Name", "Zweit"])
  end
end
