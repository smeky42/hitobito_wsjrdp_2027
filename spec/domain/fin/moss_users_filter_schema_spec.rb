# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::MossUsersFilterSchema do
  def uuids(tree)
    Wsjrdp::Filtering::Compiler.new(described_class.bound)
      .apply(Wsjrdp::Filtering::Query.parse(tree)).pluck(:moss_user_uuid)
  end

  it "selects the users needing no person, through the slot the quick filter preset pins", :aggregate_failures do
    flagged = MossUser.create!(moss_user_uuid: SecureRandom.uuid, person_not_needed: true)
    unflagged = MossUser.create!(moss_user_uuid: SecureRandom.uuid)
    preset = described_class::QUICK_FILTER[:presets].find { |entry| entry[:key] == "person_not_needed" }
    fixed = described_class::QUICK_FILTER[:fixed].find { |entry| entry[:key] == preset[:pins].sole }

    expect(uuids(fixed[:slots])).to eq([flagged.moss_user_uuid])
    expect(uuids([[["person_not_needed", "in", "nein"]]])).to eq([unflagged.moss_user_uuid])
  end
end
