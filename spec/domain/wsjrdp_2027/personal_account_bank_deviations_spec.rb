# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp2027::PersonalAccountBankDeviations do
  let(:person) do
    Person.new(sepa_name: "Jörg Hédiard", sepa_iban: "DE02 1203 0000 0000 2020 51", sepa_bic: "BYLADEMM",
      sepa_address: "Hauptstraße 3, 55595 Burgsponheim")
  end

  def account(**attrs)
    WsjrdpPersonalAccount.new(moss_account_holder_name: "Joerg Hediard", iban: "DE02120300000000202051",
      bic: "BYLADEMMXXX", street: "Hauptstraße 3", post_code: "55595", city: "Burgsponheim", **attrs)
  end

  it "ignores spacing, punctuation, transliteration, a BIC's branch XXX and fields the person leaves empty" do
    aggregate_failures do
      expect(described_class.of(account(moss_account_holder_name: "Joerg, Hediard"), person)).to eq({})
      expect(described_class.of(account(bic: nil), Person.new(sepa_iban: "DE02120300000000202051"))).to eq({})
    end
  end

  it "reads an address line without a street or with a zip prefix as the same zip code and town" do
    bank = Person.new(sepa_address: "55595 Burgsponheim")

    aggregate_failures do
      expect(described_class.of(account(street: nil), bank)).to eq({})
      expect(described_class.of(account(street: nil, city: "Bad Kreuznach"), bank)).to eq(street_and_number: "55595 Burgsponheim")
      expect(described_class.of(account(post_code: "D-55595"), person)).to eq({})
      expect(described_class.of(account(street: "Hauptstraße", post_code: "35595"),
        Person.new(sepa_address: "Hauptstraße 3, 5595 Burgsponheim"))).to include(:zip_code)
    end
  end

  it "names each differing field with the person's value, a missing one included" do
    deviations = described_class.of(account(iban: "DE89370400440532013000", moss_account_holder_name: nil), person)

    expect(deviations).to eq(iban: "DE02120300000000202051", account_holder: "Jörg Hédiard")
  end

  it "compares a personal account with the bank details stored on the current deregistration, else the person's" do
    stored = people(:yp_a_1)
    stored.update_columns(sepa_iban: "DE02120300000000202051")
    WsjrdpDeregistration.create!(person_id: stored.id, number: 1,
      form_snapshot: {"refund_iban" => "DE89370400440532013000"})

    aggregate_failures do
      expect(described_class.for_refund(account(iban: "DE89370400440532013000"), stored.reload)).not_to have_key(:iban)
      expect(described_class.for_refund(account(iban: "DE89370400440532013000"), person)).to have_key(:iban)
    end
  end

  it "names no differences of an account deleted in Moss, but of a deactivated one" do
    other_iban = "DE89370400440532013000"

    aggregate_failures do
      expect(described_class.for_refund(account(iban: other_iban, moss_status: "deleted"), person)).to eq({})
      expect(described_class.for_refund(account(iban: other_iban, moss_status: "deactivated"), person)).to have_key(:iban)
    end
  end
end
