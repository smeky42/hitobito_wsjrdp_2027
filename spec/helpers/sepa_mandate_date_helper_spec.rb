# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe SepaMandateDateHelper do
  let(:person) { people(:yp_a_1) }

  it "warns while the mandate date lies before the print, and only then" do
    person.update_columns(print_at: Date.new(2025, 9, 1), sepa_mandate_date: Date.new(2025, 6, 1))
    aggregate_failures do
      expect(helper.sepa_mandate_date_before_print_warning(person.reload)).to include("01.06.2025")

      person.update_columns(sepa_mandate_date: Date.new(2025, 9, 1))
      expect(helper.sepa_mandate_date_before_print_warning(person.reload)).to be_nil
    end
  end
end
