# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# Every request is stubbed (WebMock): no spec ever calls Moss.
describe Wsjrdp2027::MossSupplierCompletion do
  let(:base_url) { "https://moss.example.org" }
  let(:person) { people(:yp_a_1) }
  let(:actor) { people(:admin) }
  let(:supplier_id) { "4e766dfc-9e8f-4933-b8c1-216c453f19e1" }
  let(:iban) { "DE02120300000000202051" }
  let(:records) { Pathname(Dir.mktmpdir) }
  let(:record) do
    Wsjrdp2027::MossWriteRecord.start(person, action: Wsjrdp2027::MossSupplierCreation::ACTION, data: {
      "actor_id" => actor.id, "origin" => "deregistration", "account_key" => "wsjrdp", "supplier_id" => supplier_id,
      "body" => {"name" => "TN #{person.id}", "iban" => iban}
    }).tap { |record| record.update("outcome" => "created_without_number") }
  end
  let(:client) do
    Wsjrdp::Moss::Client.new(base_url: base_url, client_id: "kid_made-up", client_secret: "sk_made-up", scope: "write")
  end

  before do
    allow(Wsjrdp2027::MossWriteRecord).to receive(:root).and_return(records)
    allow(Wsjrdp::Sync::MossApi).to receive_messages(credential: nil, client: client)
    stub_request(:post, "#{base_url}/oauth2/token")
      .to_return(status: 200, body: {access_token: "t", expires_in: 3600}.to_json)
  end

  after { FileUtils.remove_entry(records) }

  def complete(**options) = described_class.new(record, actor: actor, by: "button", **options).call

  def stub_supplier(code)
    stub_request(:get, "#{base_url}/v1/suppliers/#{supplier_id}")
      .to_return(status: 200, body: {data: {id: supplier_id, code: code, name: "TN #{person.id}", status: "ACTIVE"}}.to_json)
  end

  it "waits while Moss shows only the provisional code, counting the attempts" do
    stub_supplier("TN#{person.id}")

    2.times { expect(complete.outcome).to eq("waiting") }

    expect(record.content).to include("attempts" => 2, "last_code" => "TN#{person.id}", "last_attempt_by" => "button")
    expect(record.content["exchanges"].size).to eq(3)
  end

  it "stores and links the creditor once it has its number, on both sides" do
    stub_supplier("700154")
    row = WsjrdpDeregistration.create!(person_id: person.id, number: 1)

    result = complete

    expect(result.account).to have_attributes(number: "700154", represented_person_id: person.id,
      moss_uuid: supplier_id, status: "active", account_kind: "CREDITOR")
    expect(MossSupplier.find_by(moss_supplier_uuid: supplier_id)).to have_attributes(code: "700154", moss_status: "ACTIVE")
    expect(row.reload.refund_account).to eq(result.account)
    expect(record.content).to include("outcome" => "created", "account_number" => "700154", "completed_by" => "button")
    expect(record).not_to be_open
  end

  it "moves the number from a deleted supplier with the same code to the one it read" do
    stub_supplier("700154")
    deleted = MossSupplier.create!(moss_supplier_uuid: SecureRandom.uuid, code: "700154", moss_status: "DELETED")
    account = WsjrdpPersonalAccount.create!(number: "700154", name: "TN #{person.id}", account_kind: "CREDITOR",
      moss_uuid: deleted.moss_supplier_uuid, status: "deleted")

    expect(complete.account).to eq(account)
    expect(account.reload).to have_attributes(moss_uuid: supplier_id, status: "active")
  end

  it "links a personal account the sync brought in, without asking Moss, and leaves a sent deregistration alone" do
    account = WsjrdpPersonalAccount.create!(number: "700154", name: "TN #{person.id}", moss_uuid: supplier_id)

    row = WsjrdpDeregistration.create!(person_id: person.id, number: 1, form_sent_at: Time.current)

    aggregate_failures do
      expect(complete(read: false).account).to eq(account)
      expect(account.reload.represented_person_id).to eq(person.id)
      expect(row.reload.refund_account).to be_nil
      expect(a_request(:any, /moss.example.org/)).not_to have_been_made
    end
  end

  it "leaves a creditor that stands for someone else unlinked, and says so" do
    account = WsjrdpPersonalAccount.create!(number: "700154", name: "TN #{person.id}", moss_uuid: supplier_id,
      represented_person_id: actor.id)
    row = WsjrdpDeregistration.create!(person_id: person.id, number: 1)

    expect(complete(read: false).message).to include("nicht verknüpft")
    expect(account.reload.represented_person_id).to eq(actor.id)
    expect(row.reload.refund_account).to be_nil
  end

  describe "a supplier Moss replaced by a copy under another id" do
    before { record }

    # An account whose number an active supplier of that name owns, created
    # in Moss at `created`.
    def named_account(number, iban: nil, created: Time.current, **attrs)
      supplier = MossSupplier.create!(moss_supplier_uuid: SecureRandom.uuid, code: number, name: "TN #{person.id}",
        moss_status: "ACTIVE", iban: iban, moss_created_at: created)
      WsjrdpPersonalAccount.create!(number: number, name: "TN #{person.id}", moss_uuid: supplier.moss_supplier_uuid, **attrs)
    end

    it "takes the one active supplier of that name with the IBAN sent, never one linked to another person" do
      named_account("700160", iban: "DE89370400440532013000")
      named_account("700159", iban: iban, represented_person_id: people(:yp_a_2).id)
      copy = named_account("700161", iban: iban)
      row = WsjrdpDeregistration.create!(person_id: person.id, number: 1)

      aggregate_failures do
        expect(complete(read: false).account).to eq(copy)
        expect(copy.reload.represented_person_id).to eq(person.id)
        expect(row.reload.refund_account).to eq(copy)
        expect(record.content).to include("outcome" => "created", "found_by" => "name")
      end
    end

    it "takes the only active supplier of that name whatever its IBAN" do
      copy = named_account("700161", iban: "DE89370400440532013000")
      expect(complete(read: false).account).to eq(copy)
    end

    it "skips a supplier Moss created before the attempt started" do
      named_account("700161", created: 1.day.ago)

      expect(complete(read: false).outcome).to eq("waiting")
    end

    it "skips an account refused for the person" do
      named_account("700161").deny_represented_person!(person.id)

      expect(complete(read: false).outcome).to eq("waiting")
    end

    it "waits with a hint where several fit and no IBAN settles it" do
      named_account("700160")
      named_account("700161")

      aggregate_failures do
        expect(complete(read: false).outcome).to eq("waiting")
        expect(record.content["hint"]).to include("700160, 700161")
        expect(record).to be_open
      end
    end
  end

  it "leaves the attempt untouched when a person page finds only an active number whose supplier Moss deleted" do
    gone = MossSupplier.create!(moss_supplier_uuid: SecureRandom.uuid, code: "700161", moss_status: "DELETED")
    WsjrdpPersonalAccount.create!(number: "700161", name: "TN #{person.id}", represented_person_id: person.id,
      account_kind: "CREDITOR", moss_uuid: gone.moss_supplier_uuid)
    record

    expect { described_class.complete_open(person, actor: actor) }.not_to(change { record.content })
  end

  it "ends the attempt when a person page finds a payable personal account linked by hand" do
    owner = MossSupplier.create!(moss_supplier_uuid: SecureRandom.uuid, code: "700162", moss_status: "ACTIVE")
    account = WsjrdpPersonalAccount.create!(number: "700162", name: "TN #{person.id}", represented_person_id: person.id,
      account_kind: "CREDITOR", moss_uuid: owner.moss_supplier_uuid)
    record

    described_class.complete_open(person, actor: actor)

    expect(record.content).to include("outcome" => "created", "account_number" => account.number, "found_by" => "link",
      "completed_by" => "page")
  end

  it "does nothing more for a record already completed" do
    record.update("outcome" => "created", "message" => "fertig")

    expect(complete.outcome).to eq("created")
    expect(a_request(:any, /moss.example.org/)).not_to have_been_made
  end
end
