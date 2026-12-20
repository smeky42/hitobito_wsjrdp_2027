# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# A run of the Moss CSV source from uploaded files, with a fake Moss client
# for the lookups. The data is made up (spec/fixtures/files/moss).
describe Wsjrdp::Sync::MossCsv do
  include SyncSpecHelpers

  let(:actor) { people(:cmt_leader) }
  let(:person) { people(:ul_a_1) }
  let(:documents_root) { Pathname(Dir.mktmpdir("wsjrdp-documents")) }
  let(:credential) { double(kind: nil, account_key: "lesen", version_id: nil) }
  let(:german) { "Name,Status,E-Mail,Telefonnummer,Team,Bankverbindung,Rolle\r\n" }
  let(:users_key) { described_class::Users.key }

  before do
    allow(Wsjrdp2027::DocumentStore).to receive(:root).and_return(documents_root)
    allow(Wsjrdp::Sync::MossApi).to receive_messages(credential: credential, client: client, credential_source: "YAML")
    person.update!(moss_email: "Anna.Beispiel@example.org")
    api_run = Wsjrdp::Sync::Start.new(source: :moss_api, selection: [Wsjrdp::Sync::MossApi::Users.key], client: client,
      actor: actor).call
    Wsjrdp::Sync::Apply.new(api_run, actor: actor, confirmed: true, warnings_confirmed: true).call
  end

  after { FileUtils.rm_rf(documents_root) }

  def item(filename, text) = described_class::Upload::Item.new(filename: filename, bytes: text.encode("Windows-1252").b)

  def upload(*items, account_key: "lesen", dry_run: false)
    described_class::Upload.new(files: items, actor: actor, origin: "ui", account_key: account_key, dry_run: dry_run).call
  end

  def apply(run) = Wsjrdp::Sync::Apply.new(run.reload, actor: actor, confirmed: true, warnings_confirmed: true).call

  def part(run) = run.parts.reload.find { |record| record.part_key == users_key }

  def notice_codes(run) = part(run).plan_object.warnings.map(&:code)

  it "updates phone and bank account of known users and the phone of their person, then writes it" do
    run = upload(item("users.csv", german + <<~CSV))
      Anna Beispiel,ACTIVE,anna.beispiel@example.org,+49 30 1,Team,Ja,USER
      Ben Muster,ACTIVE,BEN.MUSTER@example.org,,Team,Nein,USER
      Jürgen Doppelt,ACTIVE,ben.muster@example.org,,Team,Nein,USER
      Ohne Mail,ACTIVE,,,Team,Ja,USER
    CSV

    aggregate_failures do
      expect(run).to have_attributes(source: "moss_csv", status: "planned", selected_parts: [users_key])
      expect(part(run).counts).to eq("update" => 3)
      expect(notice_codes(run)).to contain_exactly("csv_duplicate_email", "csv_without_email")
    end

    apply(run)

    anna = MossUser.find_by!(email: "anna.beispiel@example.org")
    aggregate_failures do
      expect(anna).to have_attributes(phone: "+49 30 1", has_bank_account: true)
      expect(MossUser.find_by!(email: "ben.muster@example.org").has_bank_account).to be(false)
      expect(person.reload.additional_info["moss_phone"]).to eq("+49 30 1")
      expect(run.reload).to have_attributes(status: "applied", lifecycle: "permanent")
      expect(run.documents.sole).to have_attributes(retention: "permanent", secondary_key: "moss_users")
    end
  end

  it "creates an invited user from the one Moss user of the e-mail, and says why it creates no other" do
    MossUser.where(email: "eingeladen@example.org").delete_all
    lists["users"].push(*%w[c1 c2].map { |id| {"id" => id, "email" => "zweimal@example.org", "status" => "ACTIVE"} })
    deleted = {"id" => "b0000000-0000-4000-8000-0000000000dd", "firstName" => "deleted.user", "email" => "deleted.user.dd",
               "status" => "ACTIVE"}
    lists["users"] << deleted
    run = upload(item("users.csv", german + <<~CSV))
      ,INVITED,eingeladen@example.org,+49 1,Team,Vielleicht,USER
      deleted.user,ACTIVE,deleted.user.dd,,Team,Nein,USER
      Neu Niemand,ACTIVE,niemand@example.org,,Team,Nein,USER
      Zwei Mal,ACTIVE,zweimal@example.org,,Team,Nein,USER
      Alt Weg,DEACTIVATED,weg@example.org,,Team,Nein,USER
    CSV

    expect(notice_codes(run)).to contain_exactly("no_moss_user", "several_moss_users", "deactivated_not_in_table",
      "invalid_bank_account")
    expect(run.reload.account_key).to eq("lesen")
    apply(run)

    expect(MossUser.find_by!(email: "eingeladen@example.org")).to have_attributes(
      moss_user_uuid: "b0000000-0000-4000-8000-000000000003", status: "INVITED", phone: "+49 1", has_bank_account: nil,
      person_not_needed: false
    )
    expect(MossUser.find_by!(moss_user_uuid: deleted["id"]).person_not_needed).to be(true)
    expect(MossUser.where(email: %w[niemand@example.org weg@example.org])).to be_empty
  end

  it "changes nothing for an e-mail of several users, nor for a Moss user that Hitobito has with another e-mail" do
    MossUser.find_by!(email: "eingeladen@example.org").update_columns(email: "alt@example.org")
    MossUser.find_by!(email: "ben.muster@example.org").update_columns(email: "ANNA.beispiel@example.org")

    run = upload(item("users.csv", german + <<~CSV))
      ,INVITED,eingeladen@example.org,,Team,Nein,USER
      Anna Beispiel,ACTIVE,anna.beispiel@example.org,+49 30 1,Team,Ja,USER
    CSV

    expect(notice_codes(run)).to contain_exactly("moss_user_with_other_email", "ambiguous_moss_user")
    expect(part(run).counts).to eq({})
  end

  it "looks nothing up without an account, and reads the English export without a bank account column" do
    MossUser.where(email: "eingeladen@example.org").delete_all
    allow(client).to receive(:all).and_call_original
    run = upload(item("users.csv", "name,status,email,phone,team,role\n,INVITED,eingeladen@example.org,,Team,USER\n" \
      "Anna Beispiel,ACTIVE,anna.beispiel@example.org,,Team,USER\n"), account_key: nil)

    expect(notice_codes(run)).to eq(["not_looked_up"])
    expect(part(run).counts).to eq({})
    expect(client).not_to have_received(:all)
    expect(run.account_key).to be_nil
  end

  it "names an unknown file, a NUL in its name too, and discards it, and refuses two files of one kind, none it knows or one with a refused name" do
    run = upload(item("users.csv", german + "Anna Beispiel,ACTIVE,anna.beispiel@example.org,,Team,Ja,USER\n"),
      item("kar\u0000ten.csv", "Zeilennummer;Letzten vier Ziffern\n1;1234\n"))

    aggregate_failures do
      expect(run.additional_info["discarded_files"].sole).to include("filename" => "kar\uFFFDten.csv", "size" => 41)
      expect(run.documents.map(&:filename)).to eq(["users.csv"])
      expect { upload(item("a.csv", german), item("b.csv", german)) }
        .to raise_error(described_class::Upload::Refused) { |error| expect(error.code).to eq(:duplicate_kind) }
      expect { upload(item("karten.csv", "Zeilennummer;Ziffern\n")) }
        .to raise_error(described_class::Upload::Refused) { |error| expect(error.code).to eq(:nothing_known) }
      expect { upload(item("us/ers.csv", german)) }
        .to raise_error(described_class::Upload::Refused) { |error| expect(error.code).to eq(:invalid_filename) }
    end
  end

  it "keeps a dry run with its file temporary and never applies it" do
    run = upload(item("users.csv", german + "Anna Beispiel,ACTIVE,anna.beispiel@example.org,+49 2,Team,Ja,USER\n"),
      dry_run: true)

    expect(run).to have_attributes(lifecycle: "dry_run", status: "planned")
    expect(run.documents.sole.retention).to eq("temporary")
    expect { apply(run) }.to raise_error(Wsjrdp::Sync::Apply::Refused)
  end
end
