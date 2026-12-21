# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The records a master-data notice names, and the names of the models.
describe Fin::SyncHelper do
  let(:uuid) { "5a000000-0000-4000-8000-0000000000ab" }

  def notice(items) = Wsjrdp::Sync::Plan::Warning.new(level: "hint", code: "code_is_no_number", items: items)

  it "puts the records of a notice into a table with the columns its items fill, the number linked" do
    table = Nokogiri::HTML.fragment(helper.fin_sync_notice_table(
      notice(uuid => {"moss_name" => "Verein", "moss_code" => "700043", "moss_status" => "DELETED", "number" => "700043"}),
      {}, WsjrdpPersonalAccount
    ))

    aggregate_failures do
      expect(table.css("th").map(&:text)).to eq(%w[record moss_code moss_status uuid number].map { |c| I18n.t("fin.sync.record_columns.#{c}") })
      expect(table.css("td a").pluck("href")).to include(helper.personal_account_path("700043"))
      expect(table.css(".moss-status-deleted").map(&:text)).to eq(%w[700043 DELETED])
      expect(helper.fin_sync_notice_table?(notice(uuid => "Verein"))).to be(false)
    end
  end

  it "shows the people of a notice about Moss users as the personal account pages do, a gone one as kept, " \
    "a user without a name by its UUID" do
    person = people(:ul_a_1)
    helper.extend(FormatHelper, Fin::PersonalAccountPeopleHelper)
    allow(helper).to receive(:can?).and_return(true)
    user = {"moss_email" => "ben@example.org", "moss_status" => "INVITED"}
    gone = user.merge("person_id" => -1, "person_name" => "Weg Gelöscht", "wsjrdp_role" => "IST")
    table = Nokogiri::HTML.fragment(helper.fin_sync_notice_table(
      notice(uuid => user.merge("person_id" => person.id), "other" => gone), {}, nil
    ))

    aggregate_failures do
      expect(table.css("th").map(&:text)).to eq(%w[user moss_email moss_status person].map { |c| I18n.t("fin.sync.record_columns.#{c}") })
      expect(table.css("tr td:first-child .font-monospace").pluck("title")).to eq([uuid])
      expect(table.css("tr td:last-child").map { |td| td.text.squish })
        .to eq(["#{person.wsjrdp_role} #{person.id} #{person}".squish, "IST -1 Weg Gelöscht"])
      expect(table.css("td a").pluck("href")).to include(helper.person_path(person))
    end
  end

  it "shows the people of a notice without contract with the mark as it is now: a switch, or text without the right" do
    person = people(:ul_a_1)
    helper.extend(FormatHelper, Fin::PersonalAccountPeopleHelper)
    notice = Wsjrdp::Sync::Plan::Warning.new(level: "important", code: "moss_user_without_contract",
      items: {uuid => {"moss_email" => "ben@example.org", "person_id" => person.id}})
    allow(helper).to receive_messages(can?: true, current_ability: double(can?: true))
    switch = Nokogiri::HTML.fragment(helper.fin_sync_notice_table(notice, {}, nil))
    allow(helper).to receive_messages(can?: false, current_ability: double(can?: false))
    text = Nokogiri::HTML.fragment(helper.fin_sync_notice_table(notice, {}, nil))

    aggregate_failures do
      expect(switch.css("th.sync-now").size).to eq(1)
      expect(switch.css("td.sync-now form").pluck("action")).to eq([helper.fin_sync_switch_path("moss_access_without_contract", person)])
      expect(switch.at_css("td.sync-now input[name=on]")["value"]).to eq("1")
      expect(text.css("td.sync-now form")).to be_empty
    end
  end

  it "shows the status of a booked number as it is now, with a switch to deactivate it" do
    number = WsjrdpCostCenter.create!(number: "8100", name: "Testkostenstelle")
    allow(helper).to receive(:current_ability).and_return(double(can?: false).tap { |a| allow(a).to receive(:can?).with(:update, number).and_return(true) })
    notice = Wsjrdp::Sync::Plan::Warning.new(level: "hint", code: "booked_kept_active",
      items: {uuid => {"moss_name" => "Test", "moss_status" => "DEACTIVATED", "number" => "8100"}})

    cell = Nokogiri::HTML.fragment(helper.fin_sync_notice_table(notice, {}, WsjrdpCostCenter)).at_css("td.sync-now")

    expect(cell.at_css("form")["action"]).to eq(helper.fin_sync_switch_path("cost_center_active", number))
    expect(cell.at_css("input[name=on]")["value"]).to eq("0")
  end

  it "words the stored statuses of an account and a person as the pages do" do
    item = {"name" => "Wallet", "status" => "closed", "person_status" => "deregistered", "contract_status" => "ended"}
    notice = Wsjrdp::Sync::Plan::Warning.new(level: "hint", code: "code", items: {uuid => item})

    cells = Nokogiri::HTML.fragment(helper.fin_sync_notice_table(notice, {}, nil)).css("td").map(&:text)

    expect(cells).to include("geschlossen", "abgemeldet", "beendet")
  end

  it "names a model as the pages do" do
    expect(helper.fin_sync_model_label(MossSupplier)).to eq("Moss-Lieferant")
  end
end
