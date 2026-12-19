# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# "Synchronisation": the overview and the two sources, Moss API and Moss CSV.
# The write tier and up may use it (:import_finance).
class Fin::SyncController < Fin::FinController
  include Fin::SyncTables

  # A run's detail in a row of the runs table shows its parts closed.
  sync_tables

  # How many of the newest runs the tables show.
  RUNS_SHOWN = 200

  RUNS_POLICY = wsjrdp_expandable_table_policy prefix: "",
    columns: Fin::SyncRunsColumns::COLUMNS.codec,
    cols: {default: Fin::SyncRunsColumns::COLUMNS.default_keys},
    per_page: {default: 25}

  helper_method :sync_runs

  before_action { authorize!(:import_finance, Group) }

  def index
  end

  def moss_api
  end

  def moss_csv
  end

  # Deletes old temporary runs and dry runs, and old files.
  def purge
    result = Wsjrdp::Sync::Purge.call
    redirect_to fin_sync_path, notice: t("fin.sync.overview.purged", runs: result.runs, files: result.files)
  end

  private

  # The newest runs, of one source or all, newest first until a header sorts.
  def sync_runs(source = nil)
    runs = WsjrdpSyncRun.newest_first.includes(:started_by, :confirmed_by, :warnings_confirmed_by, :parts, :documents)
      .limit(RUNS_SHOWN)
    runs = runs.where(source: source) if source
    Wsjrdp::ExpandableTableRows.new(wsjrdp_expandable_table_state(RUNS_POLICY), runs.to_a,
      sort: Fin::SyncRunsColumns::COLUMNS.sort_expressions, tiebreaker: ->(run) { -run.id })
  end
end
