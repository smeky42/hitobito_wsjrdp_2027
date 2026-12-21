# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp2027::BankDetailSources do
  let(:person) do
    Person.new(sepa_name: "Kim Muster", sepa_iban: "DE02 1203 0000 0000 2020 51", sepa_address: "Weg 1, 12345 Ort")
  end
  let(:supplier) do
    MossSupplier.new(moss_status: "ACTIVE", iban: "de89 3704 0044 0532 0130 00", street: "Gasse 2", city: "Stadt",
      country: "AT")
  end
  let(:account) { WsjrdpPersonalAccount.new(number: "700901", owner: supplier) }
  let(:sources) { described_class.new(account, person) }

  it "gives each target only the chosen values that change it, the address as one line" do
    supplier.account_holder_name = "KIM MUSTER"
    picks = {"iban" => "personal_account", "address" => "personal_account", "account_holder" => "personal_account",
             "bic" => "bogus"}

    expect(sources.attributes_for("person", picks)).to eq(sepa_iban: "DE89370400440532013000", sepa_address: "Gasse 2, Stadt, AT")
  end

  it "gives the deregistration all four values, so its refund account is always complete" do
    person.wsjrdp_deregistrations.build(number: 1)

    expect(sources.attributes_for("deregistration", "iban" => "personal_account")).to eq(
      deregistration_refund_account_holder: "Kim Muster", deregistration_refund_iban: "DE89370400440532013000",
      deregistration_refund_bic: "", deregistration_refund_sepa_address: "Weg 1, 12345 Ort"
    )
  end

  it "names why the deregistration's bank details may not change" do
    aggregate_failures do
      expect(sources.refund_lock).to eq(:missing)
      person.wsjrdp_deregistrations.build(number: 1)
      expect(sources.refund_lock).to be_nil
      person.deregistration_receipt_created_date = Date.current
      expect(sources.refund_lock).to eq(:receipt_created)
      person.deregistration_form_created_date = Date.current
      expect(sources.refund_lock).to eq(:form_created)
      person.deregistration.tap { |sent| sent.form_sent_at = Time.current }.clear_changes_information
      expect(sources.refund_lock).to eq(:fixed)
    end
  end

  it "asks for a choice only where the shown sources differ" do
    person.sepa_iban = supplier.iban
    person.sepa_address = "Gasse 2, Stadt, AT"

    expect(sources.choice_fields).to eq(%w[account_holder])
  end

  it "neither compares nor takes the values of an account whose supplier Moss deleted" do
    supplier.moss_status = "DELETED"

    aggregate_failures do
      expect(sources.choice_fields).to eq([])
      expect(sources.attributes_for("person", "iban" => "personal_account")).to eq({})
    end
  end

  it "compares the person with stored refund details and keeps the values not picked" do
    person.wsjrdp_deregistrations.build(number: 1)
    person.deregistration_refund_iban = "DE89370400440532013000"
    person.sepa_bic = "BYLADEMM"
    person.deregistration_refund_bic = "BYLADEMMXXX"
    person.sepa_address = "Musterweg 1, 12345 Berlin"
    person.deregistration_refund_sepa_address = "Musterweg 1, 12346 Berlin"

    aggregate_failures do
      expect(sources.person_differs_from_refund?(:iban)).to be(true)
      expect(sources.person_differs_from_refund?(:bic)).to be(false)
      expect(sources.person_differs_from_refund?(:street_and_number)).to be(false)
      expect(sources.person_differs_from_refund?(:zip_code)).to be(true)
      expect(sources.values_after("deregistration", "address" => "personal_account"))
        .to include("iban" => "DE89370400440532013000", "address" => "Gasse 2, Stadt, AT")
      expect(sources.values_after("deregistration", "bic" => "person")).to include("bic" => "BYLADEMMXXX")
    end
  end

  it "compares an address by street, zip code and town, as the rows show it" do
    aggregate_failures do
      expect(sources.changed?("address", "Gasse 2, 1010 Wien, Österreich", "Gasse 2, 1010 Wien")).to be(false)
      expect(sources.changed?("address", "Weg 1, 12345 Ort, Deutschland", "Weg 1, 12345 Ort")).to be(false)
      expect(sources.changed?("address", "Weg 1, 12345 Ort", "Weg 2, 12345 Ort")).to be(true)
      supplier.assign_attributes(street: nil, post_code: nil, city: nil)
      expect(sources.values("personal_account")["address"]).to eq("")
      supplier.assign_attributes(street: "Gasse 2", post_code: "A-1010", city: "Wien")
      person.sepa_address = "Gasse 2, A-1010 Wien"
      expect(sources.comparable_value("personal_account", "address")).to eq(sources.comparable_value("person", "address"))
    end
  end
end
