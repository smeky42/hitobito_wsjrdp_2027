# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The Moss CSV parts of cost centers, cost carriers and expense accounts,
# planned and applied on rows as the reader gives them. The data is made up.
describe Wsjrdp::Sync::MossCsv::MasterRecords do
  let(:context) { Wsjrdp::Sync::Context.new(data: {}, now: Time.current, actor: people(:cmt_leader)) }
  let(:anna) { people(:ul_a_1).tap { |person| person.update_columns(first_name: "Anna Maria", last_name: "Beispiel") } }

  def item(dimension, uuid, code, **attributes)
    MossDimensionItem.create!(moss_dimension_item_uuid: "d1000000-0000-4000-8000-#{uuid.rjust(12, "0")}",
      moss_dimension_uuid: dimension, code: code, moss_status: "ACTIVE", **attributes)
  end

  def run(part_class, rows)
    part = part_class.new(context)
    plan = part.plan("rows" => rows)
    part.apply({}, plan)
    plan
  end

  it "writes name and manager of a cost center, links the manager by name drops the person of a changed name and keeps one removed by hand" do
    carrier = item(MossDimension::COST_CARRIER_UUID, "9", "1", name: "Träger")
    by_name = item(MossDimension::COST_CENTER_UUID, "1", "1", name: "Alt")
    kept = item(MossDimension::COST_CENTER_UUID, "2", "2", manager_name: "A. Beispiel", manager_person_id: people(:admin).id)
    changed = item(MossDimension::COST_CENTER_UUID, "3", "3", manager_name: "Chief Admin", manager_person_id: people(:admin).id)
    cleared = item(MossDimension::COST_CENTER_UUID, "4", "4", manager_name: "anna beispiel")
    anna
    plan = run(described_class::CostCenters, [
      {"number" => "1", "name" => "Zeltlager", "status" => "Active", "manager" => "anna  beispiel"},
      {"number" => "2", "name" => "", "status" => "Active", "manager" => "A. Beispiel"},
      {"number" => "3", "name" => "", "status" => "Active", "manager" => "Niemand Bekannt"},
      {"number" => "4", "name" => "", "status" => "Active", "manager" => "anna beispiel"}
    ])

    aggregate_failures do
      expect(plan.warnings).to be_empty
      expect(by_name.reload).to have_attributes(name: "Zeltlager", manager_name: "anna  beispiel", manager_person_id: anna.id)
      expect(kept.reload).to have_attributes(manager_person_id: people(:admin).id)
      expect(changed.reload).to have_attributes(manager_name: "Niemand Bekannt", manager_person_id: nil)
      expect(cleared.reload.manager_person_id).to be_nil
      expect(carrier.reload).to have_attributes(name: "Träger", manager_name: nil)
    end
  end

  it "writes a cost carrier only among the items of its dimension" do
    center = item(MossDimension::COST_CENTER_UUID, "1", "3", name: "Stelle")
    carrier = item(MossDimension::COST_CARRIER_UUID, "9", "3", name: "Alt")
    anna
    plan = run(described_class::CostCarriers, [{"number" => "3", "name" => "Zweckbetrieb", "status" => "Active",
                                                "manager" => "Anna Maria Beispiel"}])

    aggregate_failures do
      expect(plan.changes.map(&:key)).to eq([carrier.moss_dimension_item_uuid])
      expect(carrier.reload).to have_attributes(name: "Zweckbetrieb", manager_person_id: anna.id)
      expect(center.reload).to have_attributes(name: "Stelle", manager_name: nil)
    end
  end

  it "writes category and the other columns of an expense account, as Moss has its code" do
    account = MossExpenseAccount.create!(moss_expense_account_uuid: "e1000000-0000-4000-8000-000000000001",
      code: "4900", name: "Alt", moss_status: "DEACTIVATED", other_moss_columns: {"Old" => "1", "Kept" => "2"})
    plan = run(described_class::ExpenseAccounts, [
      {"number" => "4900", "name" => "Reisekosten", "category" => "TRAVEL", "status" => "Active",
       "other_columns" => {"Old" => "", "Tax" => "19"}},
      {"number" => "04900", "name" => "Gepolstert", "category" => "OTHER", "status" => "Active"}
    ])

    aggregate_failures do
      expect(plan.warnings.map(&:code)).to eq(["csv_no_record"])
      expect(account.reload).to have_attributes(name: "Reisekosten", category: "TRAVEL", moss_status: "DEACTIVATED",
        other_moss_columns: {"Kept" => "2", "Tax" => "19"})
    end
  end
end
