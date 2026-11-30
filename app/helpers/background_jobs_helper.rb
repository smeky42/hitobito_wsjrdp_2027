# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module BackgroundJobsHelper
  BACKGROUND_JOB_STATUSES = {
    "waiting" => ["wartet", "text-bg-light"], "overdue" => ["überfällig", "text-bg-warning"],
    "running" => ["läuft", "text-bg-info"], "error" => ["Fehler", "text-bg-warning"],
    "failed" => ["gescheitert", "text-bg-danger"], "success" => ["fertig", "text-bg-success"]
  }.freeze

  def background_job_queue_columns
    cells = {
      "job" => ->(job) { job.job },
      "parameters" => ->(job) { background_job_parameters(job.parameters) },
      "run_at" => ->(job) { safe_join([background_job_time(job.run_at), background_job_until(job.run_at)].compact) },
      "interval" => ->(job) { background_job_interval(job.interval) },
      "status" => ->(job) { background_job_status(job.status) },
      "attempts" => ->(job) { job.attempts },
      "queue" => ->(job) { job.queue },
      "created_at" => ->(job) { background_job_time(job.created_at) }
    }
    Wsjrdp::BackgroundJobColumns::QUEUE.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end

  def background_job_history_columns
    cells = {
      "job" => ->(run) { run.job },
      "started_at" => ->(run) { background_job_time(run.started_at) },
      "duration" => ->(run) { run.duration && "#{number_with_precision(run.duration, precision: 1)} s" },
      "attempt" => ->(run) { run.attempt },
      "status" => ->(run) { background_job_status(run.status) },
      "result" => ->(run) { background_job_parameters(run.payload) }
    }
    Wsjrdp::BackgroundJobColumns::HISTORY.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end

  def background_job_status(status)
    label, css = BACKGROUND_JOB_STATUSES.fetch(status.to_s, [status.to_s, "text-bg-light"])
    tag.span(label, class: "badge #{css}")
  end

  def background_job_time(time) = time && l(time.in_time_zone, format: "%d.%m. %H:%M:%S")

  # How long until a run, or how long it is overdue: "in 14 min", "3 min überfällig".
  def background_job_until(time, now: Time.current)
    return unless time

    gap = background_job_gap((time - now).abs)
    tag.div((time >= now) ? "in #{gap}" : "#{gap} überfällig", class: "text-muted small")
  end

  # The two largest units: "45 s", "14 min", "1 h 5 min", "2 d 3 h".
  def background_job_gap(seconds)
    seconds = seconds.round
    return "#{seconds} s" if seconds < 1.minute

    units = [[1.day, "d"], [1.hour, "h"], [1.minute, "min"]].filter_map do |size, unit|
      count, seconds = seconds.divmod(size)
      "#{count} #{unit}" if count.positive?
    end
    units.first(2).join(" ")
  end

  # "15 min", "1 h", "1 d"; nothing for a job that does not recur.
  def background_job_interval(seconds)
    return if seconds.blank?

    seconds = seconds.to_i
    if (seconds % 1.day).zero? then "#{seconds / 1.day} d"
    elsif (seconds % 1.hour).zero? then "#{seconds / 1.hour} h"
    elsif (seconds % 1.minute).zero? then "#{seconds / 1.minute} min"
    else
      "#{seconds} s"
    end
  end

  def background_job_parameters(values)
    values.to_h.map { |key, value| "#{key}: #{value}" }.join(" · ")
  end
end
