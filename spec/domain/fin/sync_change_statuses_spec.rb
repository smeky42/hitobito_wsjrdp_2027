# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::SyncChangeStatuses do
  let(:kept) { "5a000000-0000-4000-8000-000000000001" }
  let(:gone) { "5a000000-0000-4000-8000-000000000002" }
  let(:fresh) { "5a000000-0000-4000-8000-000000000003" }

  def change(action, key, values) = Wsjrdp::Sync::Plan::Change.new(action: action, key: key, label: key, values: values)

  it "gives a record its status once written and a number that of its owner" do
    MossSupplier.create!(moss_supplier_uuid: kept, code: "700001", moss_status: "DEACTIVATED")
    MossSupplier.create!(moss_supplier_uuid: gone, code: "700002", moss_status: "ACTIVE", moss_removed_at: Time.current)
    WsjrdpPersonalAccount.create!(number: "700001", moss_uuid: kept)
    WsjrdpPersonalAccount.create!(number: "700003")
    changes = [change("create", fresh, {"moss_status" => "ACTIVE"}), change("update", gone, {"name" => %w[A B]}),
      change("update", "number:700001", {"name" => %w[A B]}),
      change("update", "number:700003", {"moss_uuid" => [nil, fresh]}),
      change("update", "number:700004", {"moss_uuid" => [gone, nil]})]

    expect(described_class.new(Wsjrdp::Sync::MossApi::Suppliers, changes).call).to eq(
      fresh => "ACTIVE", gone => "DELETED", "number:700001" => "DEACTIVATED", "number:700003" => "ACTIVE",
      "number:700004" => nil
    )
  end
end
