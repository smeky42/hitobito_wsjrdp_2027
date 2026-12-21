# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Person::RefundBankController, type: :controller do
  before_all(setup_fixtures: true) {}

  let_it_be(:finance) { Fabricate(Group::Root::Finance.name.to_sym, group: groups(:root)).person }
  let(:person) { people(:yp_a_1) }
  let(:personal_account) { owned_personal_account("700901", name: "TN #{person.id}", supplier: {iban: "DE89370400440532013000"}) }

  before do
    person.update_columns(sepa_name: "Kim Muster", sepa_iban: "DE02120300000000202051")
    sign_in(finance)
  end

  def params(source = "personal_account") = {person_id: person.id, personal_account: personal_account.number,
                                             pick: {iban: source}, comment: "HELP-1", target: "bank_takeover_1x2", format: :turbo_stream}

  def update(...) = put(:update, params: params(...))

  it "stores the chosen values on the open deregistration with a note" do
    WsjrdpDeregistration.create!(person_id: person.id, number: 1)
    update

    aggregate_failures do
      expect(person.reload.deregistration_refund_iban).to eq("DE89370400440532013000")
      expect(person.deregistration_refund_account_holder).to eq("Kim Muster")
      expect(Note.where(subject: person).last.text).to include("HELP-1")
    end
  end

  it "refuses a deregistration whose form has been sent" do
    WsjrdpDeregistration.create!(person_id: person.id, number: 1, form_sent_at: Time.current)
    update

    aggregate_failures do
      expect(response).to have_http_status(422)
      expect(person.reload.deregistration_refund_iban).to be_blank
    end
  end

  it "refuses a personal account linked to another person" do
    personal_account.update!(represented_person: people(:yp_a_2))
    WsjrdpDeregistration.create!(person_id: person.id, number: 1)

    expect { update }.to raise_error(ActiveRecord::RecordNotFound)
  end

  it "refuses a viewer without the right to change deregistrations" do
    sign_in(people(:yp_a_2))

    expect { update }.to raise_error(CanCan::AccessDenied)
  end

  it "refuses an invalid IBAN from the chosen source" do
    personal_account.owner.update!(iban: "DE00123456780000000000")
    WsjrdpDeregistration.create!(person_id: person.id, number: 1)
    update

    aggregate_failures do
      expect(response).to have_http_status(422)
      expect(person.reload.deregistration_refund_iban).to be_blank
    end
  end

  it "refuses a choice that changes nothing, without a note" do
    WsjrdpDeregistration.create!(person_id: person.id, number: 1)
    update("person")

    aggregate_failures do
      expect(response).to have_http_status(422)
      expect(Note.where(subject: person)).to be_empty
    end
  end

  it "shows the person's bank account only to who may see the person's finances" do
    WsjrdpDeregistration.create!(person_id: person.id, number: 1)
    sign_in(people(:um_a_1))

    expect { get :edit, params: params("person") }.to raise_error(CanCan::AccessDenied)
  end

  it "shows a personal account's values only to who may see personal accounts" do
    WsjrdpDeregistration.create!(person_id: person.id, number: 1)
    sign_in(people(:um_a_1))
    allow(controller).to receive(:authorize!).and_call_original
    allow(controller).to receive(:authorize!).with(:show_finance, person)

    expect { get :edit, params: params }.to raise_error(CanCan::AccessDenied)
  end
end
