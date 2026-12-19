# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The supplier list of the Moss CSV source, with a fake Moss client for the
# lookups. The data is made up (spec/fixtures/files/moss).
describe Wsjrdp::Sync::MossCsv::Suppliers do
  include SyncSpecHelpers

  let(:actor) { people(:cmt_leader) }
  let(:documents_root) { Pathname(Dir.mktmpdir("wsjrdp-documents")) }
  let(:credential) { double(kind: nil, account_key: "lesen", version_id: nil) }
  let(:header) { "Supplier Name,Supplier Number,Status,Type,Account Holder Name,Verifier\n" }
  let!(:account) do
    WsjrdpPersonalAccount.create!(number: "700043", name: "Verein Stuttgart", moss_status: "active",
      moss_type: "COMPANY", other_moss_columns: {"Verifier" => "Alt", "VAT Name" => "Vorsteuer"})
  end

  before do
    allow(Wsjrdp2027::DocumentStore).to receive(:root).and_return(documents_root)
    allow(Wsjrdp::Sync::MossApi).to receive_messages(credential: credential, client: client, credential_source: "YAML")
  end

  after { FileUtils.rm_rf(documents_root) }

  def upload(csv, account_key: "lesen")
    item = Wsjrdp::Sync::MossCsv::Upload::Item.new(filename: "suppliers.csv", bytes: (header + csv).b)
    Wsjrdp::Sync::MossCsv::Upload.new(files: [item], actor: actor, origin: "ui", account_key: account_key).call
  end

  def apply(run) = Wsjrdp::Sync::Apply.new(run.reload, actor: actor, confirmed: true, warnings_confirmed: true).call

  def part(run) = run.parts.reload.find { |record| record.part_key == described_class.key }

  def notice_codes(run) = part(run).plan_object.warnings.map(&:code)

  it "writes account holder and type of a known account, clears a blank verifier and keeps other Moss columns" do
    run = upload(<<~CSV)
      Verein Stuttgart,700043,ACTIVE,COMPANY,Verein e.V.,
      Verein Doppelt,700043,ACTIVE,COMPANY,Anders,Neu
      Ohne Nummer,AB12,ACTIVE,COMPANY,Ohne,
    CSV

    expect(notice_codes(run)).to contain_exactly("csv_duplicate_number", "csv_invalid_number")
    apply(run)

    expect(account.reload).to have_attributes(moss_account_holder_name: "Verein e.V.", moss_type: "COMPANY",
      other_moss_columns: {"VAT Name" => "Vorsteuer"}, name: "Verein Stuttgart")
  end

  it "creates an account from the one Moss supplier of the number, and says why it creates no other" do
    WsjrdpPersonalAccount.create!(number: "700099", moss_uuid: "5a000000-0000-4000-8000-000000700050")
    lists["suppliers"].push(*%w[c1 c2].map { |id| {"id" => id, "code" => "700077", "name" => "Zweimal"} })
    lists["suppliers"] << lists["suppliers"].find { |supplier| supplier["code"] == "700131" } # repeated by paging
    run = upload(<<~CSV)
      Hostel Gdańsk,700131,ACTIVE,COMPANY,Hostel sp. z o.o.,Prüferin
      Konflikt GmbH,700050,ACTIVE,COMPANY,Konflikt GmbH,
      Zweimal,700077,ACTIVE,COMPANY,Zweimal,
      Niemand,700088,ACTIVE,COMPANY,Niemand,
    CSV

    expect(notice_codes(run)).to contain_exactly("moss_supplier_with_other_number", "several_moss_suppliers",
      "no_moss_supplier")
    allow(Wsjrdp2027::MossWriteRecord).to receive(:open).and_call_original
    apply(run)

    expect(Wsjrdp2027::MossWriteRecord).to have_received(:open).with(Wsjrdp2027::MossSupplierCreation::ACTION)

    expect(WsjrdpPersonalAccount.find_by!(number: "700131")).to have_attributes(
      moss_uuid: "5a000000-0000-4000-8000-000000700131", name: "Hostel Gdańsk", moss_status: "active",
      account_kind: "CREDITOR", moss_default_currency: "PLN", moss_account_holder_name: "Hostel sp. z o.o.",
      moss_type: "COMPANY", other_moss_columns: {"Verifier" => "Prüferin"}
    )
    expect(WsjrdpPersonalAccount.where(number: %w[700050 700077 700088])).to be_empty
  end

  it "keeps the verifier when the file lacks the column, and lists each row without a number" do
    rows = [{"number" => "700043", "name" => "Verein Stuttgart", "account_holder_name" => "Verein e.V.", "type" => "COMPANY"},
      {"number" => "", "name" => "Ohne A"}, {"number" => "", "name" => "Ohne B"}]
    plan = described_class.new(Wsjrdp::Sync::Context.new(data: {}, now: Time.current, actor: actor)).plan("rows" => rows)

    expect(plan.changes.map(&:values)).to eq([{"moss_account_holder_name" => [nil, "Verein e.V."]}])
    expect(plan.warnings.map(&:keys)).to eq([["Ohne A", "Ohne B"]])
  end

  it "looks nothing up without an account" do
    allow(client).to receive(:list).and_call_original
    run = upload("Hostel Gdańsk,700131,ACTIVE,COMPANY,Hostel,\n", account_key: nil)

    expect(notice_codes(run)).to eq(["supplier_not_looked_up"])
    expect(client).not_to have_received(:list)
  end
end
