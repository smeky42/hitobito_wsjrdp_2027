# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The API of the Synchronisation for the scripts: start a run from uploaded
# Moss exports or from the Moss API, read it, apply exactly the plans that
# were read, or delete it. Only a service token reaches it.
class Fin::SyncApiController < Fin::FinController
  skip_forgery_protection

  before_action :require_service_token
  before_action { authorize!(:import_finance, Group) }
  before_action :load_run, only: [:show, :apply, :destroy]

  rescue_from ActiveRecord::RecordNotFound do
    refuse(:not_found, status: :not_found)
  end

  def upload
    files = Array(params[:files]).select { |file| file.respond_to?(:read) }
    return refuse(:no_file) if files.empty?
    return refuse(:too_large, status: :content_too_large) if files.any? { |file| file.size > max_upload_size }

    run = Wsjrdp::Sync::MossCsv::Upload.new(files: files.map { |file| upload_item(file) }, actor: current_user,
      origin: "api", account_key: account_key(Wsjrdp::Sync::MossCsv.account_keys), dry_run: dry_run?,
      service_token: current_service_token).call
    render_run(run, status: :created)
  rescue Wsjrdp::Sync::MossCsv::Upload::Refused => e
    refuse(e.code, files: e.filenames)
  end

  # Reads the real Moss API with real credentials: never call it for a test.
  def create
    key = account_key(Wsjrdp::Sync::MossApi.account_keys)
    return refuse(:no_account) unless key

    selection = Array(params[:parts]).map(&:to_s).select { |part| Wsjrdp::Sync.parts_of(:moss_api).map(&:key).include?(part) }
    return refuse(:no_part) if selection.empty?

    credential = Wsjrdp::Sync::MossApi.credential(key)
    run = Wsjrdp::Sync::Start.new(source: Wsjrdp::Sync::MossApi::KIND, selection: selection, actor: current_user,
      client: Wsjrdp::Sync::MossApi.client(credential), credential: credential, dry_run: dry_run?,
      credential_source: Wsjrdp::Sync::MossApi.credential_source(key)).call
    render_run(run, status: :created)
  end

  def show
    render_run(@run)
  end

  def apply
    return refuse(:no_digest) if params[:plan_digest].blank?

    Wsjrdp::Sync::Apply.new(@run, actor: current_user, confirmed: true, expected_digest: params[:plan_digest].to_s,
      warnings_confirmed: params[:warnings_confirmed].to_s == "1").call
    render_run(@run)
  rescue Wsjrdp::Sync::Apply::Refused => e
    refuse(e.code, status: (e.code == :changed) ? :conflict : :unprocessable_content)
  end

  def destroy
    Wsjrdp::Sync::Destroy.call(@run)
    head :no_content
  rescue Wsjrdp::Sync::Destroy::Refused
    refuse(:not_deletable)
  end

  private

  def require_service_token
    head :forbidden unless current_service_token
  end

  def load_run
    @run = WsjrdpSyncRun.find(params[:id])
  end

  def render_run(run, status: :ok)
    render json: Wsjrdp::Sync::RunSummary.call(run.reload), status: status
  end

  # Answers {"errors": [{"code", "message"}]}.
  def refuse(code, status: :unprocessable_content, files: nil)
    message = t("fin.sync.api.errors.#{code}", files: files&.join(", "),
      default: [:"fin.sync.run.refused.#{code}", code.to_s])
    render json: {"errors" => [{"code" => code.to_s, "message" => message}], "files" => files}.compact, status: status
  end

  def dry_run? = params[:dry_run].to_s == "1"

  def max_upload_size = Wsjrdp2027::DocumentStore.max_upload_size

  def upload_item(file) = Wsjrdp::Sync::MossCsv::Upload::Item.new(filename: file.original_filename.to_s, bytes: file.read)

  # The chosen account if it may be used, nil if none was chosen.
  def account_key(allowed)
    key = params[:account_key].presence&.to_s
    raise ActiveRecord::RecordNotFound if key && allowed.exclude?(key)

    key
  end
end
