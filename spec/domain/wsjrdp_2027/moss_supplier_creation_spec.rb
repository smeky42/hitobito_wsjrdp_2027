# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# Every request is stubbed (WebMock): no spec ever calls Moss.
describe Wsjrdp2027::MossSupplierCreation do
  let(:base_url) { "https://moss.example.org" }
  let(:person) do
    people(:yp_a_1).tap { |person| person.assign_attributes(sepa_iban: "DE52120300001036892725", sepa_bic: "BYLADEM1001") }
  end
  let(:actor) { people(:admin) }
  let(:supplier_id) { "b4b13057-eb46-412e-a70c-2e2eaf5b8f69" }
  let(:client) do
    Wsjrdp::Moss::Client.new(base_url: base_url, client_id: "kid_made-up", client_secret: "sk_made-up", scope: "write",
      sleeper: ->(_seconds) {})
  end
  let(:records) { Pathname(Dir.mktmpdir) }

  before do
    allow(Wsjrdp2027::MossWriteRecord).to receive(:root).and_return(records)
    allow(Wsjrdp::Sync::MossApi).to receive(:credential).and_return(nil)
    allow(Wsjrdp::Sync::MossApi).to receive(:client).and_return(client)
    stub_request(:post, "#{base_url}/oauth2/token")
      .to_return(json({access_token: "token-write", expires_in: 3600, scope: "write"}))
  end

  after { FileUtils.remove_entry(records) }

  def json(body, status: 200, headers: {}) = {status: status, body: body.to_json,
                                              headers: {"Content-Type" => "application/json"}.merge(headers)}

  def creation(origin = "fee")
    draft = Wsjrdp2027::MossSupplierDraft.new(person, actor: actor, origin: origin)
    allow(draft).to receive_messages(account_key: "wsjrdp_write", blocking?: false)
    described_class.new(draft, actor: actor)
  end

  def stub_created(code:)
    stub_request(:post, "#{base_url}/v1/suppliers")
      .to_return(json({data: {id: supplier_id}}, status: 201, headers: {"Location" => "/v1/suppliers/#{supplier_id}"}))
    stub_request(:get, "#{base_url}/v1/suppliers/#{supplier_id}")
      .to_return(json({data: {id: supplier_id, code: code, name: "TN #{person.id}", status: "ACTIVE",
                              iban: "DE52120300001036892725"}}))
  end

  it "creates the creditor, stores and links it on both sides, and records every exchange" do
    stub_created(code: "700999")
    row = WsjrdpDeregistration.create!(person_id: person.id, number: 1)

    result = creation("deregistration").call

    expect(result.outcome).to eq("created")
    expect(result.account).to have_attributes(number: "700999", moss_uuid: supplier_id, represented_person_id: person.id)
    expect(row.reload.refund_account).to eq(result.account)
    content = result.record.content
    expect(content).to include("outcome" => "created", "supplier_id" => supplier_id, "account_number" => "700999")
    expect(content["exchanges"].map { |exchange| [exchange["step"], exchange["method"]] })
      .to eq([["token", "POST"], ["write", "POST"], ["token", "POST"], ["read", "GET"]])
    expect(content.to_json).not_to include("sk_made-up", "token-write")
  end

  it "keeps a creditor Moss gave only its provisional code as open, without storing it" do
    stub_created(code: "TN#{person.id}")

    result = creation.call

    expect(result.outcome).to eq("created_without_number")
    expect(result.record).to be_open
    expect(result.record.content).to include("supplier_id" => supplier_id, "last_code" => "TN#{person.id}", "attempts" => 1)
    expect(WsjrdpPersonalAccount.representing(person)).to be_empty
  end

  it "writes the record before the call and once Moss has answered, so a dying process leaves what it got" do
    stub_created(code: "700999")
    written = []
    allow(Wsjrdp2027::MossSupplierCompletion).to receive(:new).and_wrap_original do |original, record, **options|
      written << record.content.values_at("step", "outcome", "supplier_id").push(record.content["exchanges"].size)
      original.call(record, **options)
    end

    creation.call

    expect(written).to eq([["create", "created_without_number", supplier_id, 2]])
  end

  it "names an unanswered call unclear and tries no further one for the person" do
    stub_request(:post, "#{base_url}/v1/suppliers").to_timeout

    expect(creation.call.outcome).to eq("unclear")
    expect(creation.call).to have_attributes(outcome: "blocked", message: /Schon versucht/)
  end

  it "records a refusal or a failure before the call and lets a later attempt through", :aggregate_failures do
    stub_request(:post, "#{base_url}/v1/suppliers").to_return(json({errors: [{title: "Bad"}]}, status: 400))

    expect(creation.call.outcome).to eq("refused")
    allow(Wsjrdp::Sync::MossApi).to receive(:client).and_raise("no key")
    expect(creation.call.outcome).to eq("failed")
    expect(Wsjrdp2027::MossWriteRecord.blocking(person, described_class::ACTION)).to be_nil
    expect(a_request(:post, "#{base_url}/v1/suppliers")).to have_been_made.once
  end
end
