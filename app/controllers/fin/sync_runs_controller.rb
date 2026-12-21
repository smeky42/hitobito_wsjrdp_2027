# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The runs of the Synchronisation: start one, look at its
# plan, write it, go on after a stop, cancel it, or delete it while it is
# temporary or a dry run.
class Fin::SyncRunsController < Fin::FinController
  include Fin::SyncTables

  sync_tables changes_per_page: 50

  before_action { authorize!(:import_finance, Group) }
  before_action :no_store
  before_action :load_run, except: [:create, :upload]

  helper_method :run_format_context

  # Fetches from Moss and plans; writes nothing yet.
  #
  # This talks to the real Moss API with real credentials. AI agents (see
  # AGENTS.md): never call this action, not even with a request of your own,
  # unless the user explicitly asks for it or agrees when asked first.
  def create
    account_key = params[:account_key].to_s
    raise ActiveRecord::RecordNotFound unless Wsjrdp::Sync::MossApi.account_keys.include?(account_key)

    keys = Wsjrdp::Sync.parts_of(:moss_api).map(&:key)
    selection = Array(params[:parts]).map(&:to_s).select { |key| keys.include?(key) }
    return redirect_to(fin_sync_moss_api_path, alert: t("fin.sync.run.no_part")) if selection.empty?

    credential = Wsjrdp::Sync::MossApi.credential(account_key)
    run = Wsjrdp::Sync::Start.new(source: Wsjrdp::Sync::MossApi::KIND, selection: selection, actor: current_user,
      client: Wsjrdp::Sync::MossApi.client(credential), credential: credential, dry_run: params[:dry_run] == "1",
      credential_source: Wsjrdp::Sync::MossApi.credential_source(account_key)).call
    redirect_to fin_sync_run_path(run)
  end

  # Reads the uploaded Moss exports, keeps the known ones and plans; writes
  # nothing yet. A lookup reads the real Moss API, read only.
  def upload
    files = Array(params[:files]).select { |file| file.respond_to?(:read) }
    return redirect_to(fin_sync_moss_csv_path, alert: t("fin.sync.moss_csv.no_file")) if files.empty?
    if files.any? { |file| file.size > Wsjrdp2027::DocumentStore.max_upload_size }
      return redirect_to(fin_sync_moss_csv_path, alert: t("fin.sync.moss_csv.too_large",
        mb: Wsjrdp2027::DocumentStore.max_upload_size / 1.megabyte))
    end

    run = Wsjrdp::Sync::MossCsv::Upload.new(files: files.map { |file| upload_item(file) }, actor: current_user,
      origin: "ui", account_key: csv_account_key, dry_run: params[:dry_run] == "1").call
    redirect_to fin_sync_run_path(run)
  rescue Wsjrdp::Sync::MossCsv::Upload::Refused => e
    redirect_to fin_sync_moss_csv_path, alert: t("fin.sync.moss_csv.refused.#{e.code}", files: e.filenames.join(", "))
  end

  def show
  end

  def show_part
    @part = @run.parts.find(params[:part_id])
  end

  def apply
    Wsjrdp::Sync::Apply.new(@run, actor: current_user, confirmed: params[:confirmed] == "1",
      warnings_confirmed: params[:warnings_confirmed] == "1").call
    alert = @run.error_message.presence&.then { ERB::Util.html_escape(_1).to_str }
    redirect_to fin_sync_run_path(@run), alert: alert, notice: (t("fin.sync.run.after_apply.#{@run.status}") unless alert)
  rescue Wsjrdp::Sync::Apply::Refused => e
    redirect_to fin_sync_run_path(@run), alert: t("fin.sync.run.refused.#{e.code}")
  end

  def cancel
    if Wsjrdp::Sync::Cancel.call(@run)
      redirect_to fin_sync_run_path(@run), notice: t("fin.sync.run.cancelled")
    else
      redirect_to fin_sync_run_path(@run), alert: t("fin.sync.run.refused.not_open")
    end
  end

  def destroy
    source_path = helpers.fin_sync_source_path(@run.source)
    Wsjrdp::Sync::Destroy.call(@run)
    redirect_to source_path, notice: t("fin.sync.run.deleted")
  rescue Wsjrdp::Sync::Destroy::Refused
    redirect_to fin_sync_run_path(@run), alert: t("fin.sync.run.refused.not_deletable")
  end

  # One file of a part, for debugging.
  def file
    entry = @run.parts.flat_map(&:files).find { |candidate| candidate["name"] == params[:name] }
    path = entry && Wsjrdp::Sync::Files.root.join(entry["name"])
    raise ActiveRecord::RecordNotFound unless path && File.file?(path)

    send_file path, type: "application/json", disposition: "attachment"
  end

  private

  def load_run
    @run = WsjrdpSyncRun.find(params[:id])
  end

  # The run's page, or a row of the runs table that loads the detail.
  def run_format_context
    return Fin::AttrFormatContext.regular unless turbo_frame_request?

    Fin::AttrFormatContext.embedded(Wsjrdp::TableContext.new(level: 1, lazy: true))
  end

  def upload_item(file) = Wsjrdp::Sync::MossCsv::Upload::Item.new(filename: file.original_filename.to_s, bytes: file.read)

  # The account a lookup may use; none when none is chosen.
  def csv_account_key
    key = params[:account_key].presence
    raise ActiveRecord::RecordNotFound if key && Wsjrdp::Sync::MossCsv.account_keys.exclude?(key)

    key
  end
end
