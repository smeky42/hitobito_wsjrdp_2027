# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe PaperTrail::VersionDecorator, :draper_with_helpers do
  let(:person) { people(:cmt_leader) }

  def changes(whodunnit)
    version = PaperTrail::Version.create!(main: person, item: person, whodunnit: whodunnit, event: :impersonate)
    described_class.new(version).changes
  end

  it "names the author of an impersonation by name, also where an older entry stored the name" do
    expect(changes(people(:admin))).to include(people(:admin).to_s)
    expect(changes("Puzzle ITC")).to include("Puzzle ITC")
  end
end
