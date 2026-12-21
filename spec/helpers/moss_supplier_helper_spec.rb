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

  it "warns only about personal accounts whose bank details differ, and names one without a usable supplier" do
    person = Person.new(sepa_name: "Kim Muster", sepa_iban: "DE02120300000000202051")
    owned = ->(number, **supplier) do
      WsjrdpPersonalAccount.new(number: number, owner: MossSupplier.new(moss_supplier_uuid: SecureRandom.uuid, **supplier))
    end
    matching = owned.call("700160", account_holder_name: "Kim Muster", iban: "DE02120300000000202051")
    differing = owned.call("700161", account_holder_name: "Kim Muster", iban: "DE89370400440532013000")
    deleted = owned.call("700162", iban: "DE89370400440532013000", moss_status: "DELETED")

    expect(helper.personal_account_bank_warnings(person, [matching])).to be_nil
    warnings = helper.personal_account_bank_warnings(person, [matching, differing, deleted])
    expect(warnings).to include("700161", "700162 hat in Moss keinen Lieferanten")
    expect(warnings).not_to include("700160")
    expect(helper.refund_creditor_deviation_warning(deleted, {})).to include("keinen Lieferanten")
  end
end
