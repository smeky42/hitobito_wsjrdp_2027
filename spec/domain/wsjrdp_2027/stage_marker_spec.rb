# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027; end
require_relative "../../../app/domain/wsjrdp_2027/stage_marker"

describe Wsjrdp2027::StageMarker do
  it "leaves production unmarked" do
    aggregate_failures do
      expect(described_class.application_name("WSJ2027", "production")).to eq("WSJ2027")
      expect(described_class.icon_suffix("production")).to eq("")
    end
  end

  it "marks development with DEV and its own icon" do
    aggregate_failures do
      expect(described_class.application_name("WSJ2027", "development")).to eq("[DEV] WSJ2027")
      expect(described_class.icon_suffix("development")).to eq("-development")
    end
  end

  it "marks any other stage with its upper-case name and the staging icon" do
    aggregate_failures do
      expect(described_class.application_name("WSJ2027", "staging")).to eq("[STAGING] WSJ2027")
      expect(described_class.application_name("WSJ2027", "test")).to eq("[TEST] WSJ2027")
      expect(described_class.icon_suffix("test")).to eq("-staging")
    end
  end
end
