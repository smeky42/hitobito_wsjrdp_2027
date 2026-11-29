# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe FeeReductionHelper do
  let(:person) { people(:yp_a_1) }

  describe "#fee_reduction_planned_line" do
    it "says nothing while no reduction is planned" do
      expect(helper.fee_reduction_planned_line(person)).to be_nil
    end

    it "names the planned reduction with its reason and ticket" do
      person.planned_total_fee_reduction = 500
      person.planned_total_fee_reduction_hint = "Härtefall"
      person.planned_total_fee_reduction_issue = "HELP-9"

      expect(helper.fee_reduction_planned_line(person))
        .to include("Geplant: reduziert um 500€ · Härtefall (").and include("HELP-9</a>)")
    end
  end
end
