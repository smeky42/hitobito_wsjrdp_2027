# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Standalone: the match needs neither the app nor a database.
require "active_support"
require "active_support/core_ext"
module Wsjrdp; end
require_relative "../../../../app/domain/wsjrdp/sync"
require_relative "../../../../app/domain/wsjrdp/sync/moss_csv"
require_relative "../../../../app/domain/wsjrdp/sync/moss_csv/manager_match"

describe Wsjrdp::Sync::MossCsv::ManagerMatch do
  let(:match) do
    described_class.new([[1, "Anna Maria", "Beispiel"], [2, "Ben", "Muster"], [3, "Ben", "Muster"],
      [4, "Carla", "Neu"], [5, "Carla Sophie", "Neu"], [6, "Dora", nil]])
  end

  it "takes the full first name first, ignoring case and spaces" do
    expect([match.person_id(" anna   maria BEISPIEL "), match.person_id("Carla Neu"), match.person_id("Dora")])
      .to eq([1, 4, 6])
  end

  it "takes the first word of the first name when the full name matches nobody" do
    expect(match.person_id("Anna Beispiel")).to eq(1)
  end

  it "links no name that matches several people or nobody" do
    expect([match.person_id("Ben Muster"), match.person_id("Unbekannt"), match.person_id(" ")]).to eq([nil, nil, nil])
  end
end
