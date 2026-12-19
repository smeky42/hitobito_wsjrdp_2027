# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe SepaMandateDateHelper do
  def stored(**attrs) = Person.instantiate(attrs.transform_keys(&:to_s))

  it "warns while the mandate date lies before the print, and only then" do
    person = stored(print_at: Date.new(2025, 9, 1), sepa_mandate_date: Date.new(2025, 6, 1))
    aggregate_failures do
      expect(helper.sepa_mandate_date_before_print_warning(person)).to be_present

      person.sepa_mandate_date = Date.new(2025, 9, 1)
      expect(helper.sepa_mandate_date_before_print_warning(person)).to be_nil
    end
  end

  it "counts a bank account field as changed only where its value differs, spacing and case aside" do
    person = stored(sepa_iban: "DE02 1203 0000 0000 2020 51", sepa_name: "Kim")
    person.sepa_iban = "de02120300000000202051"
    person.sepa_name = "Alex"

    aggregate_failures do
      expect(helper.sepa_value_changed?(person, :sepa_iban)).to be(false)
      expect(helper.sepa_value_changed?(person, :sepa_name)).to be(true)
    end
  end
end
