# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Person::MossSupplierController do
  before_all(setup_fixtures: true) {}

  let_it_be(:finance) { Fabricate(Group::Root::Finance.name.to_sym, group: groups(:root)).person }
  let_it_be(:reader) { Fabricate(Group::Root::FinanceReader.name.to_sym, group: groups(:root)).person }
  let(:person) { people(:yp_a_1) }

  before { sign_in(finance) }

  it "opens the form for the page it is asked from" do
    get :new, params: {person_id: person.id, origin: "deregistration"}, format: :turbo_stream

    expect(assigns(:draft).origin).to eq("deregistration")
  end

  # Master data and a bank account the form needs nothing more for.
  def complete_form_data
    expense_account = MossExpenseAccount.create!(moss_expense_account_uuid: SecureRandom.uuid, moss_status: "ACTIVE")
    item = MossDimensionItem.create!(moss_dimension_item_uuid: SecureRandom.uuid,
      moss_dimension_uuid: MossDimension::COST_CENTER_UUID, moss_status: "ACTIVE")
    WsjrdpLedgerAccount.find_or_initialize_by(number: "41030").update!(moss_uuid: expense_account.moss_expense_account_uuid)
    WsjrdpCostCenter.find_or_initialize_by(number: "8000").update!(moss_uuid: item.moss_dimension_item_uuid)
    WsjrdpSphere.find_or_initialize_by(number: "3").update!(moss_uuid: SecureRandom.uuid)
    MossTeam.find_or_initialize_by(name: "Finance").update!(moss_team_uuid: SecureRandom.uuid, status: "ACTIVE")
    person.update_columns(sepa_iban: "DE52120300001036892725", country: "DE")
  end

  def creation_returning(outcome, problems: [])
    result = Wsjrdp2027::MossSupplierCreation::Result.new(outcome: outcome, supplier_id: nil, account: nil,
      message: "abgelehnt", record: nil, problems: problems)
    allow(Wsjrdp2027::MossSupplierCreation).to receive(:new).and_return(instance_double(Wsjrdp2027::MossSupplierCreation, call: result,
      unavailable_reason: nil))
    result
  end

  it "sends nothing while the form is incomplete" do
    post :create, params: {person_id: person.id, origin: "fee", moss_supplier: {iban: ""}}, format: :turbo_stream

    expect(assigns(:result)).to be_nil
    expect(a_request(:any, /getmoss/)).not_to have_been_made
  end

  context "with views" do
    render_views

    it "keeps the button disabled without a write account, and says why" do
      allow(Wsjrdp::Sync::MossApi).to receive(:account_keys).and_return([])

      get :new, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream

      expect(response.body).to include("Kein Moss-Konto mit Scope write", "disabled")
    end

    it "shows Moss's errors at their fields when Moss refuses" do
      complete_form_data
      creation_returning("refused", problems: [Wsjrdp::Moss::Error::Problem.new(type: "ERR_VALIDATION_FAILED",
        title: "t", detail: "IBAN ungültig", pointer: "#/iban")])

      post :create, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream

      expect(response.body).to include("IBAN ungültig", "is-invalid")
    end
  end

  context "while Moss gives the creditor number" do
    let(:records) { Pathname(Dir.mktmpdir) }

    before do
      allow(Wsjrdp2027::MossWriteRecord).to receive(:root).and_return(records)
      completion = instance_double(Wsjrdp2027::MossSupplierCompletion,
        call: Wsjrdp2027::MossSupplierCompletion::Result.new(outcome: "waiting", account: nil, message: ""))
      allow(Wsjrdp2027::MossSupplierCompletion).to receive(:new).and_return(completion)
    end

    after { FileUtils.remove_entry(records) }

    def open_record(started) = Wsjrdp2027::MossWriteRecord.start(person, action: "create_supplier", data: {})
      .tap { |record| record.update("outcome" => "created_without_number", "started_at" => started.utc.iso8601, "attempts" => 2) }

    it "asks again from the page, then hands over to the background job" do
      open_record(10.seconds.ago)
      expect { get :refresh, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream }
        .not_to change(Delayed::Job, :count)

      open_record(70.seconds.ago)
      expect { get :refresh, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream }
        .to change(Delayed::Job, :count).by(1)
    end

    context "with views" do
      render_views

      it "shows the next read while it waits" do
        open_record(10.seconds.ago)

        get :refresh, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream

        expect(response.body).to include("spinner-border", "moss_supplier/refresh?origin=fee")
      end

      it "names the account holder to enter in Moss once the creditor is in" do
        open_record(10.seconds.ago).update("account_holder" => "Kim Muster")
        account = WsjrdpPersonalAccount.create!(number: "700154", name: "TN #{person.id}")
        allow(Wsjrdp2027::MossSupplierCompletion).to receive(:new).and_return(instance_double(Wsjrdp2027::MossSupplierCompletion,
          call: Wsjrdp2027::MossSupplierCompletion::Result.new(outcome: "created", account: account, message: "")))

        post :complete, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream

        expect(response.body).to include("Kreditor 700154", "Kim Muster")
      end
    end
  end

  it "names the person who logged in, not the one impersonated, as the author" do
    impersonated = Fabricate(Group::Root::Finance.name.to_sym, group: groups(:root)).person
    sign_in(impersonated)
    session[:origin_user] = finance.id

    post :create, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream

    expect(assigns(:draft).body[:externalUserId]).to eq(finance.id.to_s)
  end

  it "drafts nothing for a person who has a creditor" do
    WsjrdpPersonalAccount.create!(number: "700001", name: "TN #{person.id}", represented_person_id: person.id)

    get :new, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream

    expect(assigns(:draft)).to be_nil
  end

  it "hands the form's values to the call" do
    complete_form_data
    result = creation_returning("created_without_number")

    post :create, params: {person_id: person.id, origin: "fee", moss_supplier: {town: "Berlin"}}, format: :turbo_stream

    expect(assigns(:result)).to eq(result)
    expect(Wsjrdp2027::MossSupplierCreation).to have_received(:new)
      .with(having_attributes(class: Wsjrdp2027::MossSupplierDraft), actor: finance)
    expect(assigns(:draft).value("town")).to eq("Berlin")
  end

  it "refuses the read tier" do
    sign_in(reader)

    expect { get :new, params: {person_id: person.id, origin: "fee"}, format: :turbo_stream }
      .to raise_error(CanCan::AccessDenied)
  end
end
