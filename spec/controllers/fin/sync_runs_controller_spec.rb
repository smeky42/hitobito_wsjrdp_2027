# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The pages of a run. The Moss client is a fake: no request leaves the
# process. The data is made up (spec/fixtures/files/moss).
describe Fin::SyncRunsController do
  include SyncSpecHelpers

  before_all(setup_fixtures: true) {}

  let_it_be(:admin) { Fabricate(Group::Root::Admin.name.to_sym, group: groups(:root)).person }
  let(:users_key) { Wsjrdp::Sync::MossApi::Users.key }

  before do
    allow(Wsjrdp::Sync::MossApi).to receive_messages(account_keys: ["default"], credential: nil, credential_source: nil, client: client)
    sign_in(admin)
  end

  def run_with(keys = [users_key])
    Wsjrdp::Sync::Start.new(source: "moss_api", selection: keys, client: client, actor: admin).call
  end

  it "fetches the chosen parts and what they need, then shows the plan" do
    post :create, params: {account_key: "default", parts: [users_key]}

    run = WsjrdpSyncRun.last
    expect(response).to redirect_to(fin_sync_run_path(run))
    expect(run.parts.map(&:part_key)).to eq(Wsjrdp::Sync.expand([users_key]))
    expect(run.parts.size).to eq(3)
    expect(run).to have_attributes(status: "planned", lifecycle: "temporary")
    expect(MossUser.count).to eq(0)
  end

  it "starts a dry run when asked" do
    post :create, params: {account_key: "default", parts: [users_key], dry_run: "1"}

    expect(WsjrdpSyncRun.last.lifecycle).to eq("dry_run")
  end

  it "deletes a temporary run and returns to its source" do
    run = run_with

    delete :destroy, params: {id: run.id}

    expect(response).to redirect_to(fin_sync_moss_api_path)
    expect(WsjrdpSyncRun.exists?(run.id)).to be(false)
  end

  it "keeps a permanent run" do
    run = run_with
    run.update_columns(lifecycle: "permanent")

    delete :destroy, params: {id: run.id}

    expect(flash[:alert]).to eq(I18n.t("fin.sync.run.refused.not_deletable"))
    expect(WsjrdpSyncRun.exists?(run.id)).to be(true)
  end

  it "refuses an account without a usable version" do
    expect { post :create, params: {account_key: "other", parts: [users_key]} }
      .to raise_error(ActiveRecord::RecordNotFound)
  end

  it "asks again when no known part is chosen" do
    post :create, params: {account_key: "default", parts: ["moss_api.gone"]}

    expect(response).to redirect_to(fin_sync_moss_api_path)
    expect(WsjrdpSyncRun.count).to eq(0)
  end

  it "writes a run once confirmed" do
    run = run_with

    post :apply, params: {id: run.id, confirmed: "1"}

    expect(run.reload.status).to eq("applied")
    expect(MossUser.count).to eq(4)
    expect(flash[:notice]).to be_present
  end

  it "stops a write that waits too long for a lock, leaves the part to write, and says why" do
    run = run_with
    allow_any_instance_of(Wsjrdp::Sync::MossApi::ListPart).to receive(:apply).and_raise(ActiveRecord::LockWaitTimeout)

    post :apply, params: {id: run.id, confirmed: "1"}

    aggregate_failures do
      expect(run.reload).to have_attributes(status: "stopped", error_message: I18n.t("fin.sync.run.lock_timeout"))
      expect(run.parts.map(&:status).uniq).to eq(["planned"])
      expect(flash[:alert]).to eq(I18n.t("fin.sync.run.lock_timeout"))
      expect(flash[:notice]).to be_nil
    end
  end

  it "shows one part of a run on its own page" do
    run = run_with

    get :show_part, params: {id: run.id, part_id: run.parts.last.id}

    expect(response).to be_successful
    expect(assigns(:part)).to eq(run.parts.last)
  end

  it "shows no part of another run" do
    run = run_with

    expect { get :show_part, params: {id: run_with.id, part_id: run.parts.last.id} }
      .to raise_error(ActiveRecord::RecordNotFound)
  end

  it "does not write without the second confirmation when there are warnings" do
    apply_first = run_with
    Wsjrdp::Sync::Apply.new(apply_first, actor: admin, confirmed: true, warnings_confirmed: false).call
    lists["users"] = []
    run = run_with

    post :apply, params: {id: run.id, confirmed: "1"}

    expect(run.reload.status).to eq("planned")
    expect(flash[:alert]).to eq(I18n.t("fin.sync.run.refused.warnings_not_confirmed"))
    expect(MossUser.in_moss.count).to eq(4)
  end

  it "cancels a run" do
    run = run_with

    post :cancel, params: {id: run.id}

    expect(run.reload.status).to eq("cancelled")
  end

  it "hands out a file of the run, and none of another run" do
    run = run_with
    other = run_with

    get :file, params: {id: run.id, name: run.parts.last.files.last["name"]}
    expect(response).to be_successful

    expect { get :file, params: {id: run.id, name: other.parts.last.files.last["name"]} }
      .to raise_error(ActiveRecord::RecordNotFound)
  end

  describe "an upload of Moss exports" do
    let(:users_csv) { "name,status,email,phone,team,role\nAnna Beispiel,ACTIVE,anna.beispiel@example.org,+49 1,Team,USER\n" }

    before { allow(Wsjrdp2027::DocumentStore).to receive(:root).and_return(sync_root) }

    def file(name, text) = Rack::Test::UploadedFile.new(StringIO.new(text), "text/csv", original_filename: name)

    it "keeps the known file, plans, and shows the run" do
      post :upload, params: {files: [file("users.csv", users_csv), file("other.csv", "a;b\n1;2\n")], dry_run: "1",
                             account_key: ""}

      run = WsjrdpSyncRun.last
      expect(response).to redirect_to(fin_sync_run_path(run))
      expect(run).to have_attributes(source: "moss_csv", lifecycle: "dry_run", account_key: nil)
      expect(run.documents.map(&:filename)).to eq(["users.csv"])
    end

    it "refuses two files of one kind" do
      post :upload, params: {files: [file("a.csv", users_csv), file("b.csv", users_csv)]}

      expect(response).to redirect_to(fin_sync_moss_csv_path)
      expect(flash[:alert]).to include("a.csv, b.csv")
      expect(WsjrdpSyncRun.count).to eq(0)
    end

    it "refuses an account that cannot look up" do
      expect { post :upload, params: {files: [file("users.csv", users_csv)], account_key: "other"} }
        .to raise_error(ActiveRecord::RecordNotFound)
    end
  end

  it "refuses the audit tier" do
    extern = Group::Extern.create!(name: "Extern", parent: groups(:root))
    sign_in(Fabricate(Group::Extern::FinanceAuditor.name.to_sym, group: extern).person)

    expect { get :show, params: {id: 0} }.to raise_error(CanCan::AccessDenied)
  end

  describe "the run's page" do
    render_views

    it "shows a run's changes and the form that writes it" do
      run = run_with

      get :show, params: {id: run.id}

      expect(response).to be_successful
      expect(response.headers["Cache-Control"]).to include("no-store")
      page = Nokogiri::HTML(response.body)
      parts = page.css("#main tr.exp-row[aria-controls^='sp#{run.id}-']")
      expect(parts.size).to eq(3)
      expect(parts.pluck("aria-expanded").uniq).to eq(["false"])
      expect(page.css("a[href='#{fin_sync_run_part_path(run, part_id: run.parts.first.id)}']")).to be_present
      expect(page.at_css("#sync-apply")).to be_present
      users = run.parts.find_by!(part_key: users_key)
      expect(page.css("tr.exp-row[aria-controls^='sc#{users.id}-']").size).to eq(4)
    end

    it "names the files of a CSV run, kept and discarded, and links the file at its part" do
      allow(Wsjrdp2027::DocumentStore).to receive(:root).and_return(sync_root)
      csv = "name,status,email,phone,team,role\nAnna Beispiel,ACTIVE,anna.beispiel@example.org,,Team,USER\n"
      run = Wsjrdp::Sync::MossCsv::Upload.new(actor: admin, origin: "ui", files: [
        Wsjrdp::Sync::MossCsv::Upload::Item.new(filename: "users.csv", bytes: csv),
        Wsjrdp::Sync::MossCsv::Upload::Item.new(filename: "karten.csv", bytes: "a;b\n")
      ]).call

      get :show, params: {id: run.id}

      document = run.documents.sole
      page = Nokogiri::HTML(response.body)
      expect(page.css("#sync-uploads li").size).to eq(2)
      expect(page.css("a[href='#{wsjrdp_document_path(document)}']").size).to eq(2)
    end

    it "shows a master-data part on its page: a supplier linked to its account, a notice's records as a table, " \
       "the changes without DELETED" do
      WsjrdpPersonalAccount.create!(number: "700043", name: "Verein Stuttgart")
      lists["suppliers"] << lists["suppliers"].third.merge("id" => "5a000000-0000-4000-8000-0000000000ee", "status" => "DELETED")
      run = run_with([Wsjrdp::Sync::MossApi::Suppliers.key])
      part = run.parts.sole

      get :show_part, params: {id: run.id, part_id: part.id}

      page = Nokogiri::HTML(response.body)
      changes = page.css("tr.exp-row[aria-controls^='sc#{part.id}-']")
      aggregate_failures do
        expect(page.css("a[href='#{personal_account_path("700043")}']")).to be_present
        expect(page.css("details table td").map(&:text)).to include(I18n.t("fin.sync.number_problems.letters"))
        expect(changes.map(&:text).join).to include("ACTIVE")
        expect(changes.map(&:text).join).not_to include("DELETED")
      end
    end

    it "still shows a part no longer in the registry" do
      run = run_with
      run.parts.last.update_columns(part_key: "moss_api.gone")

      get :show, params: {id: run.id}

      expect(response).to be_successful
      expect(response.body).to include("moss_api.gone")
    end

    it "links a notice's records that are in the table, teams with their status" do
      Wsjrdp::Sync::Apply.new(run_with, actor: admin, confirmed: true, warnings_confirmed: false).call
      lists["teams"].first["teamLeadId"] = "b0000000-0000-4000-8000-0000000000fe"
      run = run_with

      get :show, params: {id: run.id}

      path = moss_team_path(MossTeam.find_by!(name: "Team Eins"))
      item = Nokogiri::HTML(response.body).css("#main details tr").find { |tr| tr.at_css("a[href='#{path}']") }
      expect(item.css("a").pluck("href").uniq).to eq([path])
    end

    it "puts a notice's chip at the value it is about, and links a person" do
      person = people(:ul_a_1)
      person.update!(moss_email: "ben.muster@example.org")
      run = run_with

      get :show, params: {id: run.id}

      page = Nokogiri::HTML(response.body)
      person_values = page.css("dt").select { |dt| dt["title"] == "person_id" }.map(&:next_element)
      expect(person_values.map { |dd| dd.css(".badge").text }).to include(I18n.t("fin.sync.notice_labels.without_person"))
      expect(person_values.flat_map { |dd| dd.css("a").pluck("href") }).to include(person_path(person))
    end

    it "answers a row of the runs table with the run's detail in its frame, without buttons" do
      run = run_with
      request.headers["Turbo-Frame"] = "bkframe-sr-#{run.id}"

      get :show, params: {id: run.id}

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("turbo-frame#bkframe-sr-#{run.id} tr.exp-row[aria-controls^='sp#{run.id}-']")).to be_present
      expect(page.at_css("#sync-apply")).to be_nil
    end

    it "shows no buttons once a run has ended, also when it ended at once with nothing to do" do
      Wsjrdp::Sync::Apply.new(run_with, actor: admin, confirmed: true, warnings_confirmed: false).call
      run = run_with

      get :show, params: {id: run.id}

      expect(run.reload.status).to eq("unchanged")
      expect(Nokogiri::HTML(response.body).css("#main .btn-primary, #main .btn-outline-secondary")).to be_empty
    end
  end
end
