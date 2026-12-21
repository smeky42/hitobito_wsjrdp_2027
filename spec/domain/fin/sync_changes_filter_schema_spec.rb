# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::SyncChangesFilterSchema do
  def row(status)
    change = Wsjrdp::Sync::Plan::Change.new(action: "update", key: "k", label: "k", values: {})
    Fin::SyncChangesColumns::Row.new(change: change, notices: [], position: 0, moss_status: status)
  end

  it "filters by Moss status, for the master-data parts only" do
    rows = [row("ACTIVE"), row("DELETED"), row(nil)]
    kept = described_class.compile(Wsjrdp::Filtering::Query.parse(described_class::NOT_DELETED),
      schema: described_class.bound, relation: rows)

    aggregate_failures do
      expect(kept.map(&:moss_status)).to eq(["ACTIVE", nil])
      expect(described_class.master_part?(Wsjrdp::Sync::MossCsv::Suppliers)).to be(true)
      expect(described_class.master_part?(Wsjrdp::Sync::MossApi::Users)).to be(false)
    end
  end
end
