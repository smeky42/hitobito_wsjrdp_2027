# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe PaperTrail::Version do
  it "stores a person given as author by id, so the log finds the author" do
    author = people(:admin)

    version = described_class.new(whodunnit: author)

    expect(version.whodunnit).to eq(author.id.to_s)
    expect(version.perpetrator).to eq(author)
  end
end
