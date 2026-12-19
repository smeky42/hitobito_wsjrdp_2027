# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::PersonalAccountPeopleHelper do
  it "links each helpdesk ticket of all the person's deregistrations once" do
    person = Person.new
    person.wsjrdp_deregistrations.build(number: 1, issue: "HELP-1 und FIN-2")
    person.wsjrdp_deregistrations.build(number: 2, issue: "wieder HELP-1")

    expect(helper.personal_account_deregistration_tickets(person).map { |link| Capybara.string(link).text })
      .to eq(%w[HELP-1 FIN-2])
  end

  it "shows the person's bank values in the deviations only to who may see the person's finances" do
    row = Struct.new(:account, :person, :bank_deviations).new(
      WsjrdpPersonalAccount.new(iban: "DE89370400440532013000"), Person.new, {iban: "DE02120300000000202051"}
    )
    allow(helper).to receive(:can?).with(:show_finance, row.person).and_return(false, true)

    aggregate_failures do
      expect(helper.personal_account_bank_deviations(row)).not_to include("DE02120300000000202051")
      expect(helper.personal_account_bank_deviations(row)).to include("DE02120300000000202051")
    end
  end
end
