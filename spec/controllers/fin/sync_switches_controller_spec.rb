# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The marks a notice of the Synchronisation lets one switch.
describe Fin::SyncSwitchesController do
  before_all(setup_fixtures: true) {}

  let_it_be(:admin) { Fabricate(Group::Root::Admin.name.to_sym, group: groups(:root)).person }
  let(:person) { people(:ul_a_1) }

  def switch(key, record, on) = patch(:update, params: {switch: key, id: record.id, on: on}, format: :turbo_stream)

  it "sets and clears a mark of a person, and answers with the switch as it is now" do
    sign_in(admin)

    switch("moss_access_without_contract", person, "1")

    expect(person.reload.moss_access_without_contract).to be(true)
    expect(response.body).to include("sync-switch-moss_access_without_contract-#{person.id}")
    switch("moss_access_without_contract", person, "0")
    expect(person.reload.moss_access_without_contract).to be(false)
  end

  it "deactivates a number, but leaves a deleted one alone" do
    sign_in(admin)
    session[:max_finance_permission] = "finance_manage"
    active = WsjrdpCostCenter.create!(number: "8100", name: "Aktiv")
    deleted = WsjrdpCostCenter.create!(number: "8101", name: "Weg", status: "deleted")

    switch("cost_center_active", active, "0")

    expect(active.reload.status).to eq("deactivated")
    expect { switch("cost_center_active", deleted, "1") }.to raise_error(CanCan::AccessDenied)
  end

  it "refuses who lacks the right of the mark" do
    sign_in(people(:yp_a_1))

    expect { switch("moss_access_without_contract", person, "1") }.to raise_error(CanCan::AccessDenied)
    expect(person.reload.moss_access_without_contract).to be_falsey
  end
end
