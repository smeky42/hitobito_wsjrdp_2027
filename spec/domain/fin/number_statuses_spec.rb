# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::NumberStatuses do
  it "leaves deleting and undeleting to the manage tier" do
    aggregate_failures do
      expect(described_class.choosable("active", manage: false)).to eq(%w[active deactivated])
      expect(described_class.choosable("deleted", manage: false)).to eq(%w[deleted])
      expect(described_class.choosable("deleted", manage: true)).to eq(%w[active deactivated deleted])
    end
  end
end
