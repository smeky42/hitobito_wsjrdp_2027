# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::PersonalAccountPeopleController do
  before_all(setup_fixtures: true) {}

  let_it_be(:finance) { Fabricate(Group::Root::Finance.name.to_sym, group: groups(:root)).person }
  let_it_be(:reader) { Fabricate(Group::Root::FinanceReader.name.to_sym, group: groups(:root)).person }
  let(:person) { people(:yp_a_1) }
  let(:other) { people(:yp_a_2) }
  let!(:account) { WsjrdpPersonalAccount.create!(number: "700001", name: "TN #{person.id}") }

  before { sign_in(finance) }

  it "links a personal account to the person it names, with who did it and how" do
    post :bulk, params: {bulk_action: "link", ids: [account.id]}

    expect(account.reload.represented_person_id).to eq(person.id)
    expect(account.represented_person_link_meta)
      .to include("author_id" => finance.id, "automatic_manual" => "manual", "classification_string" => "name")
  end

  it "rejects the person" do
    post :bulk, params: {bulk_action: "dismiss", ids: [account.id]}

    expect(account.reload.denied_represented_person_ids).to eq([person.id])
  end

  it "brings a rejected suggestion back" do
    account.deny_represented_person!(person.id)

    post :restore, params: {number: account.number}

    expect(account.reload.denied_represented_person_ids).to eq([])
  end

  it "unlinks a person" do
    account.update_columns(represented_person_id: person.id, represented_person_link_meta: {"author_id" => finance.id})

    post :bulk_linked, params: {bulk_action: "unlink", linked_ids: [account.id]}

    expect(account.reload).to have_attributes(represented_person_id: nil, represented_person_link_meta: {})
  end

  it "shows the suggestions to the read tier" do
    sign_in(reader)

    get :index

    expect(response).to be_successful
  end

  context "with the page" do
    render_views

    it "preselects only the personal accounts whose bank details all match" do
      person.update_columns(sepa_iban: "DE02120300000000202051", sepa_name: "Kim Muster", sepa_bic: nil, sepa_address: nil)
      bank = {iban: "DE02120300000000202051", account_holder_name: "Kim Muster"}
      account.update!(owner: MossSupplier.create!(moss_supplier_uuid: SecureRandom.uuid, moss_status: "ACTIVE", **bank))
      other.update_columns(sepa_iban: "DE89370400440532013000", sepa_name: "Alex Muster")
      owned_personal_account("700002", name: "TN #{other.id}", supplier: {iban: "DE89370400440532013000"})
      owned_personal_account("700003", name: "TN #{person.id}", supplier: bank.merge(moss_status: "DELETED"))

      get :index

      expect(response.body).to match(/data-preselected=.\[#{account.id}\]./)
    end

    it "lists a linked personal account in the second table" do
      account.update_columns(represented_person_id: person.id, represented_person_link_meta: {"author_id" => finance.id})

      get :index

      expect(response.body).to match(/name=.linked_ids\[\]. type=.checkbox. value=.#{account.id}./)
    end
  end

  it "refuses a link to the read tier" do
    sign_in(reader)

    expect { post :bulk, params: {bulk_action: "link", ids: [account.id]} }.to raise_error(CanCan::AccessDenied)
  end
end
