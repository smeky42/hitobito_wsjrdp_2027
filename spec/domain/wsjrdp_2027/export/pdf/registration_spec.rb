# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp2027::Export::Pdf::Registration do
  let(:person) { people(:cmt_leader) }
  let(:tags) { "<b>&amp;</b>" }

  def pdf_text = PDF::Inspector::Text.analyze(described_class.render(person, false)).strings.join(" ")

  {"an adult" => {birthday: Date.new(1990, 1, 2)},
   "a minor with one contact" => {birthday: 15.years.ago.to_date, additional_contact_single: true},
   "a minor with two contacts" => {birthday: 15.years.ago.to_date, additional_contact_single: false}}.each do |who, attrs|
    it "prints tags in the input as text for #{who}" do
      person.assign_attributes(last_name: "L#{tags}", town: "T#{tags}", sepa_name: "S#{tags}", sepa_address: "A#{tags}",
        sepa_iban: "DE89370400440532013000", additional_contact_name_a: "C#{tags}", additional_contact_name_b: "D#{tags}",
        **attrs)

      text = pdf_text

      expect(text).to include("L#{tags}", "T#{tags}", "S#{tags}", "A#{tags}")
      expect(text).not_to match(/[LTSACD]&/)
    end
  end
end
