# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe PersonInstallmentsHelper do
  let(:person) { people(:yp_a_1) }

  it "links the plan in effect to the fee page" do
    expect(helper.installments_status_attr(person))
      .to include(person_fee_path(person, anchor: "payment_plan_#{person.id}"))
  end

  it "shows a planned plan below the one in effect" do
    person.planned_custom_installments_string = "2026: 100"
    person.save!

    expect(helper.installments_status_attr(person)).to include("Geplant: ")
  end
end
