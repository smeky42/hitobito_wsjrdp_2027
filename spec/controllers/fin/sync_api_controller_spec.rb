# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The API of the Synchronisation for the scripts. The data is made up; no
# request leaves the process.
describe Fin::SyncApiController do
  before_all(setup_fixtures: true) {}

  let_it_be(:finance) { Fabricate(Group::Root::Finance.name.to_sym, group: groups(:root)).person }
  let(:documents_root) { Pathname(Dir.mktmpdir("wsjrdp-documents")) }
  let(:users_csv) { "name,status,email,phone,team,role\nAnna Beispiel,ACTIVE,anna@example.org,+49 1,Team,USER\n" }

  before do
    allow(Wsjrdp2027::DocumentStore).to receive(:root).and_return(documents_root)
    MossUser.create!(moss_user_uuid: "c0000000-0000-4000-8000-000000000001", email: "anna@example.org", status: "ACTIVE")
    request.headers["X-Token"] = token(%w[finance:read finance:write]).plain_token
  end

  after { FileUtils.rm_rf(documents_root) }

  def token(scopes) = ServiceToken.create!(layer: groups(:root), name: scopes.join(" "), permission: "layer_and_below_read",
    scopes: scopes, acting_person: finance)

  def file(name, text) = Rack::Test::UploadedFile.new(StringIO.new(text), "text/csv", original_filename: name)

  def planned_run
    Wsjrdp::Sync::MossCsv::Upload.new(actor: finance, origin: "api",
      files: [Wsjrdp::Sync::MossCsv::Upload::Item.new(filename: "users.csv", bytes: users_csv)]).call
  end

  def json = response.parsed_body

  it "starts a run from the uploaded files and answers its plan" do
    post :upload, params: {files: [file("users.csv", users_csv), file("x.csv", "a;b\n")], dry_run: "1"}

    expect(response).to have_http_status(:created)
    expect(json).to include("source" => "moss_csv", "lifecycle" => "dry_run", "can_be_applied" => false,
      "discarded_files" => [a_hash_including("filename" => "x.csv")])
    expect(json.keys).to include(*%w[id status lifecycle error can_be_applied can_be_deleted warnings_to_confirm plan_digest stats
      discarded_files parts])
    expect(json["discarded_files"].sole.keys).to match_array(%w[filename size reason])
    expect(json["parts"].sole).to include("key" => "moss_csv.users", "status" => "planned", "counts" => {"update" => 1},
      "error" => nil, "notices" => [])
    expect(WsjrdpDocument.last.origin_service_token).to be_present
  end

  it "refuses two files of one kind, naming them" do
    post :upload, params: {files: [file("a.csv", users_csv), file("b.csv", users_csv)]}

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to include("errors" => [a_hash_including("code" => "duplicate_kind")], "files" => %w[a.csv b.csv])
  end

  it "applies the plans that were read" do
    run = planned_run

    post :apply, params: {id: run.id, plan_digest: run.plan_digest}

    expect(json).to include("status" => "applied", "lifecycle" => "permanent")
    expect(MossUser.find_by!(email: "anna@example.org").phone).to eq("+49 1")
  end

  it "refuses to apply when the plans changed since they were read" do
    run = planned_run

    post :apply, params: {id: run.id, plan_digest: "0" * 64}

    expect(response).to have_http_status(:conflict)
    expect(run.reload.status).to eq("planned")
  end

  it "deletes a run that has not written" do
    run = planned_run

    delete :destroy, params: {id: run.id}

    expect(response).to have_http_status(:no_content)
    expect(WsjrdpSyncRun.exists?(run.id)).to be(false)
  end

  it "answers a signed-in person with 403" do
    request.headers["X-Token"] = nil
    sign_in(finance)

    get :show, params: {id: 0}

    expect(response).to have_http_status(:forbidden)
  end

  it "refuses a token that may only read" do
    request.headers["X-Token"] = token(%w[finance:read]).plain_token

    expect { get :show, params: {id: 0} }.to raise_error(CanCan::AccessDenied)
  end
end
