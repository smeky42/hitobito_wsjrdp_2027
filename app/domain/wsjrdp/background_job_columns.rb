# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Column definitions of the two tables of Einstellungen › Hintergrund-Jobs:
# the queue (Wsjrdp::BackgroundJobs::Queued) and the logged runs
# (Wsjrdp::BackgroundJobs::Run).
module Wsjrdp::BackgroundJobColumns
  STATUS_ORDER = %w[failed error running overdue waiting].freeze

  QUEUE = Wsjrdp::ExpandableTableColumns.define(css_prefix: "bjq") do |c|
    c.column key: "job", abbr: "jb", label: "Job", width: "10rem", grow: 3, truncate: true,
      sort: ->(job) { job.job }, default: true
    c.column key: "parameters", abbr: "pa", label: "Parameter", width: "5rem", grow: 2, truncate: true,
      sort: ->(job) { job.parameters.to_s }, default: true
    c.column key: "run_at", abbr: "ra", label: "Nächster Lauf", width: "8rem", tabular_nums: true,
      sort: ->(job) { job.run_at || Time.zone.at(0) }, default: true
    c.column key: "interval", abbr: "iv", label: "Intervall", width: "5.5rem", numeric: true,
      sort: ->(job) { job.interval.to_i }, default: true
    c.column key: "status", abbr: "st", label: "Status", width: "6rem",
      sort: ->(job) { STATUS_ORDER.index(job.status) }, default: true
    c.column key: "attempts", abbr: "at", label: "Versuche", width: "6rem", numeric: true,
      sort: ->(job) { job.attempts.to_i }, default: true
    c.column key: "queue", abbr: "qu", label: "Queue", width: "5rem", sort: ->(job) { job.queue.to_s }
    c.column key: "created_at", abbr: "ca", label: "Eingereiht", width: "8rem", tabular_nums: true,
      sort: ->(job) { job.created_at || Time.zone.at(0) }
  end

  HISTORY = Wsjrdp::ExpandableTableColumns.define(css_prefix: "bjh") do |c|
    c.column key: "job", abbr: "jb", label: "Job", width: "10rem", grow: 3, truncate: true,
      sort: ->(run) { run.job }, default: true
    c.column key: "started_at", abbr: "sa", label: "Start", width: "8rem", tabular_nums: true,
      sort: ->(run) { run.started_at || Time.zone.at(0) }, sort_first: "desc", default: true
    c.column key: "duration", abbr: "du", label: "Dauer", width: "5rem", numeric: true,
      sort: ->(run) { run.duration.to_f }, default: true
    c.column key: "attempt", abbr: "at", label: "Versuch", width: "5.5rem", numeric: true,
      sort: ->(run) { run.attempt.to_i }, default: true
    c.column key: "status", abbr: "st", label: "Ergebnis", width: "6rem",
      sort: ->(run) { run.status.to_s }, default: true
    c.column key: "result", abbr: "re", label: "Rückmeldung", width: "6rem", grow: 2, truncate: true,
      sort: ->(run) { run.payload.to_s }, default: true
  end
end
