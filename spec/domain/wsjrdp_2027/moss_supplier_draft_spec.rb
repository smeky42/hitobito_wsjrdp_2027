# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp2027::MossSupplierDraft do
  let(:person) do
    people(:yp_a_1).tap do |person|
      person.assign_attributes(sepa_name: "Patrick Mayer", sepa_iban: "DE52 1203 0000 1036 8927 25",
        sepa_bic: "BYLADEM1001", sepa_address: "Wartburgplatz 4, 80804 München")
    end
  end
  let(:actor) { people(:admin) }

  def draft(origin, values = {}) = described_class.new(person, actor: actor, origin: origin, values: values)

  # The number row, owned by a Moss record of this status.
  def owned(model, number, uuid, status)
    owner = (model == WsjrdpLedgerAccount) ? MossExpenseAccount.new(moss_expense_account_uuid: uuid) :
      MossDimensionItem.new(moss_dimension_item_uuid: uuid, moss_dimension_uuid: MossDimension::COST_CENTER_UUID)
    owner.update!(code: number, moss_status: status)
    model.find_or_initialize_by(number: number).update!(moss_uuid: uuid)
  end

  it "builds the body from the person's account, cost center 8000 and the Moss ids of the defaults" do
    owned(WsjrdpLedgerAccount, "41030", "00000000-0000-0000-0000-000000041030", "ACTIVE")
    owned(WsjrdpCostCenter, "8000", "00000000-0000-0000-0000-000000008000", "ACTIVE")
    WsjrdpSphere.find_or_initialize_by(number: "3").update!(moss_uuid: "00000000-0000-0000-0000-000000000003")
    MossTeam.find_or_initialize_by(name: "Finance").update!(moss_team_uuid: "00000000-0000-0000-0000-00000000f1a0",
      status: "ACTIVE")
    fee = draft("fee")

    expect(fee.body).to eq(externalUserId: actor.id.to_s, name: "TN #{person.id}", status: "ACTIVE",
      defaultPaymentMethod: "SEPA", currency: "EUR", iban: "DE52120300001036892725", bic: "BYLADEM1001",
      defaultExpenseAccountId: "00000000-0000-0000-0000-000000041030",
      defaultCostCenterId: "00000000-0000-0000-0000-000000008000",
      defaultCostCarrierId: "00000000-0000-0000-0000-000000000003",
      defaultTeamId: "00000000-0000-0000-0000-00000000f1a0",
      address: {streetAddress: "Wartburgplatz 4", postCode: "80804", city: "München", country: "DE"})
    expect(fee.checks).to be_empty
    expect(fee.account_holder).to eq("Patrick Mayer")
  end

  it "starts the Abmeldung page's form from the refund account and cost center 8010, offered first" do
    person.deregistration_refund_iban = "DE02120300000000202051"

    expect(draft("deregistration").defaults).to include("iban" => "DE02120300000000202051", "cost_center" => "8010",
      "ledger_account" => "41030")
    expect(draft("deregistration").preferred_cost_centers).to eq(%w[8010 8000])
    expect(draft("fee").defaults["iban"]).to eq("DE52120300001036892725")
    expect(draft("fee").preferred_cost_centers).to eq(%w[8000 8010])
    expect(draft("deregistration").prefill_note).to start_with("Vorbelegt aus Rückzahlungskonto der Abmeldung (ohne Kontoinhaber*in, IBAN DE0212")
  end

  it "offers as defaults only numbers whose owner is active in Moss, whatever their own status" do
    owned(WsjrdpLedgerAccount, "41030", "00000000-0000-0000-0000-000000041030", "DEACTIVATED")
    owned(WsjrdpCostCenter, "8000", "00000000-0000-0000-0000-000000008000", "ACTIVE")
    WsjrdpCostCenter.find_by(number: "8000").update!(status: "deleted")

    expect(draft("fee").form.errors[:cost_center]).to be_empty
    expect(draft("fee").form.errors[:ledger_account]).to include("ist in Moss nicht wählbar")
  end

  it "takes the form's values and puts what is wrong on their fields" do
    changed = draft("fee", "iban" => "", "country" => "Deutschland", "town" => "Berlin")

    expect(changed.body).to include(address: hash_including(city: "Berlin"))
    expect(changed.body).not_to have_key(:iban)
    expect(changed).to be_blocking
    expect(changed.form.errors.to_hash).to include(iban: ["fehlt"], country: ["ist kein ISO-Code wie DE"])
  end

  it "puts Moss's errors on the field their pointer names, the others on the whole" do
    problem = ->(pointer) { Wsjrdp::Moss::Error::Problem.new(type: "ERR_VALIDATION_FAILED", title: "t", detail: pointer, pointer: pointer) }

    errors = draft("fee").form(moss_problems: [problem.call("#/address.postCode"), problem.call("#/name")]).errors

    expect(errors[:zip_code]).to eq(["#/address.postCode"])
    expect(errors[:base]).to include("#/name")
  end
end
