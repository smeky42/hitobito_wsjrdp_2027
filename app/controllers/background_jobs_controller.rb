# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Einstellungen › Hintergrund-Jobs: the queue of Delayed Job and the logged
# runs (Wsjrdp::BackgroundJobs). Read only, admins only.
class BackgroundJobsController < ApplicationController
  include Wsjrdp::TableStateful

  before_action { authorize!(:background_jobs, Person) }

  helper_method :jobs, :queue_rows, :history_rows

  QUEUE_POLICY = wsjrdp_expandable_table_policy prefix: "bq",
    columns: Wsjrdp::BackgroundJobColumns::QUEUE,
    cols: {default: Wsjrdp::BackgroundJobColumns::QUEUE.default_keys},
    sort: {default: [["run_at", "asc"]]},
    per_page: {default: 50}

  HISTORY_POLICY = wsjrdp_expandable_table_policy prefix: "bh",
    columns: Wsjrdp::BackgroundJobColumns::HISTORY,
    cols: {default: Wsjrdp::BackgroundJobColumns::HISTORY.default_keys},
    sort: {default: [["started_at", "desc"]]},
    per_page: {default: 50}

  def index
  end

  private

  def jobs = @jobs ||= Wsjrdp::BackgroundJobs.new

  def queue_rows
    @queue_rows ||= Wsjrdp::ExpandableTableRows.new(wsjrdp_expandable_table_state(QUEUE_POLICY), jobs.queued,
      sort: Wsjrdp::BackgroundJobColumns::QUEUE.sort_expressions, tiebreaker: ->(job) { job.id })
  end

  def history_rows
    @history_rows ||= Wsjrdp::ExpandableTableRows.new(wsjrdp_expandable_table_state(HISTORY_POLICY), jobs.history,
      sort: Wsjrdp::BackgroundJobColumns::HISTORY.sort_expressions, tiebreaker: ->(run) { -run.id })
  end
end
