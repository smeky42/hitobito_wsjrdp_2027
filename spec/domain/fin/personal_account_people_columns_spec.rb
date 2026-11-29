# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::PersonalAccountPeopleColumns do
  it "sorts names with the numbers in them by value" do
    names = ["TN 1023", "tn 144", "TN 82", "Lieferant"]

    expect(names.sort_by { |name| described_class.natural_key(name) }).to eq(["Lieferant", "TN 82", "tn 144", "TN 1023"])
  end
end
