# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::PersonalAccountPersonLinks do
  let(:iban) { "DE02 1203 0000 0000 2020 51" }
  let(:other_iban) { "DE89 3704 0044 0532 0130 00" }

  def personal_account(number, person, iban:, **attrs)
    owned_personal_account(number, name: "TN #{person.id}", supplier: {iban: iban}, **attrs)
  end

  it "finds the iban in the person's mandate or in the deregistration's form" do
    aggregate_failures do
      expect(described_class.iban_source(iban, sepa_iban: iban.delete(" "), refund_iban: nil)).to eq(:sepa)
      expect(described_class.iban_source(iban, sepa_iban: other_iban, refund_iban: iban.downcase)).to eq(:refund)
      expect(described_class.iban_source(iban, sepa_iban: other_iban, refund_iban: nil)).to be_nil
      expect(described_class.iban_source(nil, sepa_iban: nil, refund_iban: nil)).to be_nil
    end
  end

  it "groups the personal accounts named after a person, and lists linked and deviating accounts apart" do
    matching, not_matching, elsewhere, denied, done = %i[yp_a_1 yp_a_2 ist_a_1 ist_b_1 admin].map { |key| people(key) }
    [matching, not_matching, denied, done].each { |person| person.update_columns(sepa_iban: iban) }
    done.update_columns(sepa_name: nil, sepa_bic: nil, sepa_address: nil)
    personal_account("700001", matching, iban: iban)
    personal_account("700002", not_matching, iban: other_iban)
    personal_account("700003", elsewhere, iban: other_iban, represented_person_id: done.id)
    personal_account("700004", denied, iban: iban).deny_represented_person!(denied.id)
    personal_account("700005", done, iban: iban, represented_person_id: done.id)
    WsjrdpPersonalAccount.create!(number: "700006", name: "TN-#{matching.id}")
    links = described_class.new

    aggregate_failures do
      expect(links.matching.map(&:key)).to eq(["700001"])
      expect(links.not_matching.map(&:key)).to eq(["700002"])
      expect(links.denied.map(&:key)).to eq(["700004"])
      expect(links.linked.map { |row| [row.key, row.person] }).to eq([["700003", done], ["700005", done]])
      expect(links.deviating.map { |row| [row.key, row.bank_deviations] }).to eq([["700003", {iban: iban.delete(" ")}]])
    end
  end
end
