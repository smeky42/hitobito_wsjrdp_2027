# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Person::BlockService do
  it "logs a block with the author's id, so the log finds the author" do
    author = people(:admin)
    person = people(:cmt_leader)

    described_class.new(person, current_user: author).block!

    version = PaperTrail::Version.where(item: person, event: "block_person").last
    expect(version.whodunnit).to eq(author.id.to_s)
    expect(version.perpetrator).to eq(author)
  end
end
