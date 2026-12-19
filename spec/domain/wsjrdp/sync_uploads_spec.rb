# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The files a run was started with: temporary documents of the run, made
# permanent with it, deleted with it.
describe Wsjrdp::Sync::Uploads do
  let(:root) { Pathname(Dir.mktmpdir("wsjrdp-documents")) }
  let(:actor) { people(:cmt_leader) }
  let(:csv) { "name,status,email,phone,team,role\nErika Muster,ACTIVE,erika@example.org,,Team,USER\n" }

  before { allow(Wsjrdp2027::DocumentStore).to receive(:root).and_return(root) }
  after { FileUtils.rm_rf(root) }

  def new_run(**attributes)
    WsjrdpSyncRun.create!(source: "moss_csv", status: "planned", started_at: Time.current, started_by: actor, **attributes)
  end

  def upload(run)
    described_class.store!(run, StringIO.new(csv), filename: "users.csv", kind: "moss_users", origin: "ui", by: actor)
  end

  it "keeps a file as a temporary document of the run, in the run's folder, for the write tier" do
    run = new_run
    document = upload(run)

    expect(document.reload).to have_attributes(subject: run, key: "sync_upload", secondary_key: "moss_users",
      retention: "temporary", readable_by: ["finance"], origin: "ui")
    expect(described_class.folder(run.id).children.size).to eq(1)
    expect(run.documents).to eq([document])
  end

  it "makes the documents permanent with the run, and a rollback takes it back" do
    run = new_run(status: "applying")
    document = upload(run)

    ActiveRecord::Base.transaction do
      run.make_permanent!(while_status: "applying")
      raise ActiveRecord::Rollback
    end
    expect(document.reload.retention).to eq("temporary")

    run.make_permanent!(while_status: "applying")
    expect(document.reload.retention).to eq("permanent")
  end

  it "lets no request write once its run was cancelled or deleted, and keeps a run with a permanent document" do
    run = new_run(status: "deleting", started_at: 100.days.ago)
    upload(run).update_columns(retention: "permanent")

    aggregate_failures do
      expect { run.make_permanent!(while_status: "applying") }.to raise_error(Wsjrdp::Sync::Superseded)
      expect(run.reload.lifecycle).to eq("temporary")
      run.update!(status: "planned")
      expect { Wsjrdp::Sync::Destroy.call(run) }.to raise_error(Wsjrdp::Sync::Destroy::Refused)
      expect([Wsjrdp::Sync::Purge.preview.runs, Wsjrdp::Sync::Purge.call.runs]).to eq([0, 0])
    end
  end

  it "is deleted with a temporary run, the folder and a stray file included" do
    run = new_run
    upload(run)
    File.write(described_class.folder(run.id).join(".tmp-cut-off"), "x")

    expect(Wsjrdp::Sync::Destroy.call(run)).to eq(2)

    expect(WsjrdpDocument.where(subject_type: "WsjrdpSyncRun", subject_id: run.id)).to be_empty
    expect(File.exist?(described_class.folder(run.id))).to be(false)
  end

  it "never deletes a permanent document, and never lets a person's document be temporary" do
    run = new_run
    document = upload(run)
    document.update_columns(retention: "permanent")

    expect { Wsjrdp2027::DocumentStore.delete_temporary!([document]) }.to raise_error(ArgumentError)
    expect(WsjrdpDocument.new(subject: people(:yp_a_1), retention: "temporary").tap(&:valid?).errors[:retention])
      .to be_present
  end

  it "is cleaned up after 90 days with its run, and a folder without run at once, but kept while its run is busy" do
    allow(Wsjrdp::Sync::Files).to receive(:root).and_return(root.join("raw").tap(&:mkpath))
    old = new_run(started_at: 100.days.ago)
    upload(old).update_columns(created_at: 100.days.ago)
    busy = upload(new_run(status: "applying", started_at: 100.days.ago, progress_deadline_at: 1.hour.from_now))
    busy.update_columns(created_at: 100.days.ago)
    gone = described_class.folder(WsjrdpSyncRun.maximum(:id) + 1)
    FileUtils.mkdir_p(gone)
    File.write(gone.join("left.csv"), "x")

    preview = Wsjrdp::Sync::Purge.preview
    result = Wsjrdp::Sync::Purge.call

    expect(result).to eq(preview)
    expect(result).to have_attributes(runs: 1, files: 2)
    expect(File.exist?(gone)).to be(false)
    expect(WsjrdpDocument.where(subject_type: "WsjrdpSyncRun")).to eq([busy])
  end

  it "keeps the uploads of a run made while it cleans up" do
    made = nil
    allow(WsjrdpSyncRun).to receive(:ids).and_wrap_original do |original|
      original.call.tap { made ||= new_run.tap { |run| upload(run) } }
    end

    Wsjrdp::Sync::Purge.call

    expect(made.documents.count).to eq(1)
  end
end
