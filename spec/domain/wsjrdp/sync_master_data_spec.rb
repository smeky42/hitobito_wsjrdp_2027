# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe "Wsjrdp::Sync master data" do
  include SyncSpecHelpers

  let(:admin) { people(:cmt_leader) }
  let(:suppliers_key) { Wsjrdp::Sync::MossApi::Suppliers.key }
  let(:cost_centers_key) { Wsjrdp::Sync::MossApi::CostCenters.key }
  let(:old_supplier) { "5a000000-0000-4000-8000-0000000000ee" }

  def start(keys)
    Wsjrdp::Sync::Start.new(source: :moss_api, selection: keys, client: client, actor: admin,
      now: Time.zone.parse("2026-11-27 10:00:00 UTC")).call
  end

  def apply(run) = Wsjrdp::Sync::Apply.new(run.reload, actor: admin, confirmed: true, warnings_confirmed: true).call

  def plan(run, key) = run.parts.reload.find { |part| part.part_key == key }.plan_object

  def notices(run, key) = plan(run, key).warnings.to_h { |notice| [notice.code, notice.items.keys] }

  it "copies the items of its dimension only and links their numbers" do
    MossDimensionItem.create!(moss_dimension_item_uuid: "e2000000-0000-4000-8000-000000000003",
      moss_dimension_uuid: MossDimension::COST_CARRIER_UUID, code: "3", moss_status: "ACTIVE")
    WsjrdpCostCenter.create!(number: "3300", name: "", status: "deactivated")

    run = start([cost_centers_key])
    apply(run)

    aggregate_failures do
      expect(Wsjrdp::Sync.expand([cost_centers_key])).to eq([cost_centers_key])
      expect(plan(run, cost_centers_key).changes.map(&:key)).to include("number:3300", "number:3800")
      expect(MossDimensionItem.cost_carriers.sole.moss_removed_at).to be_nil
      expect(WsjrdpCostCenter.find_by!(number: "3300")).to have_attributes(name: "Foodhouse", status: "active",
        owner: have_attributes(moss_status: "ACTIVE", last_seen_at: be_present))
      expect(WsjrdpCostCenter.find_by!(number: "3800")).to have_attributes(status: "active",
        moss_uuid: "e1000000-0000-4000-8000-000000000002")
      expect(start([cost_centers_key]).status).to eq("unchanged")
    end
  end

  it "copies the items of every other active dimension and marks those of a deleted one removed" do
    key = Wsjrdp::Sync::MossApi::DimensionItems.key
    dimension = lists["dimensions"].last.merge("id" => "c0000000-0000-4000-8000-000000000004", "name" => "Projekt",
      "status" => "ACTIVE")
    lists["dimensions"] << dimension
    item = lists["dimensions/#{MossDimension::COST_CENTER_UUID}/items"].first
    lists["dimensions/#{dimension["id"]}/items"] = [
      item.merge("id" => "e4000000-0000-4000-8000-000000000001", "dimensionId" => dimension["id"], "name" => "Messe", "code" => nil)
    ]
    cost_center = MossDimensionItem.create!(moss_dimension_item_uuid: item["id"],
      moss_dimension_uuid: MossDimension::COST_CENTER_UUID, code: "3300", moss_status: "ACTIVE")

    run = start([key])
    apply(run)

    aggregate_failures do
      expect(plan(run, key).changes.map(&:label)).to eq(["Projekt: Messe"])
      expect(MossDimensionItem.other_dimensions.sole).to have_attributes(name: "Messe", moss_dimension_uuid: dimension["id"],
        moss_status: "ACTIVE", moss_removed_at: nil)
      expect(cost_center.reload.moss_removed_at).to be_nil
    end

    dimension["status"] = "DELETED"
    apply(start([key]))

    expect(MossDimensionItem.other_dimensions.sole.moss_removed_at).to be_present
  end

  it "moves a number from a deleted supplier to the new one of the same code, and reports what it cannot link" do
    MossSupplier.create!(moss_supplier_uuid: old_supplier, code: "700050", name: "Konflikt GmbH", moss_status: "DELETED")
    WsjrdpPersonalAccount.create!(number: "700050", name: "Konflikt GmbH", status: "deleted", moss_uuid: old_supplier)
    WsjrdpPersonalAccount.create!(number: "700043", name: "Verein Stuttgart (alt)")
    lists["suppliers"] << lists["suppliers"].first.merge("id" => "5a000000-0000-4000-8000-0000000001ff")
    lists["suppliers"] << lists["suppliers"].third.merge("id" => old_supplier, "status" => "DELETED")
    lists["suppliers"].second["name"] = "Hostel Gdansk"

    run = start([suppliers_key])
    apply(run)

    aggregate_failures do
      expect(Wsjrdp::Sync.expand([suppliers_key])).to eq([suppliers_key])
      expect(notices(run, suppliers_key)).to eq(
        "several_candidates" => %w[5a000000-0000-4000-8000-0000000001ff 5a000000-0000-4000-8000-000000700043],
        "code_is_no_number" => %w[5a000000-0000-4000-8000-0000000000ab]
      )
      expect(WsjrdpPersonalAccount.find_by!(number: "700050")).to have_attributes(status: "active",
        moss_uuid: "5a000000-0000-4000-8000-000000700050")
      expect(WsjrdpPersonalAccount.find_by!(number: "700043").moss_uuid).to be_nil
      expect(WsjrdpPersonalAccount.find_by!(number: "700131")).to have_attributes(account_kind: "CREDITOR",
        name: "Hostel Gdansk", owner: have_attributes(currency: "PLN", default_team_uuid: "a0000000-0000-4000-8000-000000000001"))
      expect(MossSupplier.count).to eq(6)
    end

    lists["suppliers"].second["name"] = "Hostel Gdańsk"
    rerun = start([suppliers_key])

    aggregate_failures do
      expect(notices(rerun, suppliers_key)).to include("name_changed" => %w[5a000000-0000-4000-8000-000000700131])
      expect(plan(rerun, suppliers_key).changes.find { |change| change.key == "number:700131" }.values)
        .to eq("name" => ["Hostel Gdansk", "Hostel Gdańsk"])
    end
  end

  it "pads an expense account code, keeps a booked number active and every number while a list is short" do
    path = Wsjrdp::Sync::MossApi::LedgerAccounts.path
    key = Wsjrdp::Sync::MossApi::LedgerAccounts.key
    MossExpenseAccount.create!(moss_expense_account_uuid: "ea000000-0000-4000-8000-0000000000aa", code: "77700",
      moss_status: "ACTIVE")
    WsjrdpLedgerAccount.create!(number: "77700", moss_uuid: "ea000000-0000-4000-8000-0000000000aa")
    WsjrdpLedgerAccount.create!(number: "01000", name: "Konzessionen")
    DatevBooking.create!(buchungs_guid: SecureRandom.uuid, account_number: "01000", account_kind: "EXPENSE",
      offsetting_account_number: "1200", offsetting_account_kind: "BANK",
      base_amount: 1, transaction_amount: 1, debit_credit: "D", base_currency: "EUR", booking_date: Date.new(2026, 2, 1))
    allow(client).to receive(:list).and_call_original
    allow(client).to receive(:list).with(path, params: {sort: anything}, page_size: anything)
      .and_return(SyncSpecHelpers::FakeMossClient::FakeList.new(records: lists.fetch("expense-accounts"), total_items: 5))

    run = start([key])
    apply(run)

    aggregate_failures do
      expect(notices(run, key)).to include("incomplete", "booked_kept_active" => ["ea000000-0000-4000-8000-000000001000"])
      expect(WsjrdpLedgerAccount.find_by!(number: "01000")).to have_attributes(status: "active",
        moss_uuid: "ea000000-0000-4000-8000-000000001000")
      expect(WsjrdpLedgerAccount.find_by!(number: "41030")).to have_attributes(name: "Teilnehmendenbeiträge",
        account_kind: "UNKNOWN")
      expect(WsjrdpLedgerAccount.find_by!(number: "77700").moss_uuid).to eq("ea000000-0000-4000-8000-0000000000aa")
    end
  end
end
