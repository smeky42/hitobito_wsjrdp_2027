# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp
  # What the database tells about the background jobs (Delayed Job): the queue
  # (delayed_jobs, which forgets a job once it has run) and the runs of the
  # jobs that log them (background_job_log_entries).
  #
  #   jobs = Wsjrdp::BackgroundJobs.new
  #   jobs.queued   # [Queued]
  #   jobs.history  # [Run], newest first
  #   jobs.counts   # {"waiting" => 12, "running" => 0, ...}
  class BackgroundJobs
    # A queued job runs late by this much before it counts as overdue.
    OVERDUE_AFTER = 5.minutes
    HISTORY_LIMIT = 500
    STATUSES = %w[waiting overdue running error failed].freeze

    Queued = Data.define(:id, :job, :parameters, :run_at, :status, :attempts, :last_error, :interval, :queue,
      :priority, :locked_by, :created_at, :handler)

    Run = Data.define(:id, :job, :job_id, :started_at, :finished_at, :attempt, :status, :payload) do
      def duration = started_at && finished_at && (finished_at - started_at)
    end

    def initialize(now: Time.current)
      @now = now
    end

    def queued
      @queued ||= Delayed::Job.order(:run_at, :id).map { |job| queued_of(job) }
    end

    def history
      @history ||= BackgroundJobLogEntry.order(started_at: :desc, id: :desc).limit(HISTORY_LIMIT).map do |entry|
        Run.new(id: entry.id, job: entry.job_name, job_id: entry.job_id, started_at: entry.started_at,
          finished_at: entry.finished_at, attempt: entry.attempt, status: entry.status, payload: entry.payload.to_h)
      end
    end

    def counts = STATUSES.index_with { |status| queued.count { |job| job.status == status } }

    # The queued job that has waited longest past its time; nil when none is overdue.
    def most_overdue = queued.select { |job| job.status == "overdue" }.min_by(&:run_at)

    private

    def queued_of(job)
      payload = payload_of(job)
      Queued.new(id: job.id, job: payload ? payload.class.name : job_name_of(job.handler),
        parameters: payload.respond_to?(:parameters) ? payload.parameters.compact : {},
        run_at: job.run_at, status: status_of(job), attempts: job.attempts, last_error: job.last_error,
        interval: payload.try(:interval), queue: job.queue, priority: job.priority, locked_by: job.locked_by,
        created_at: job.created_at, handler: job.handler)
    end

    # A job whose class is gone keeps its name in the handler.
    def payload_of(job)
      job.payload_object
    rescue Delayed::DeserializationError
      nil
    end

    def job_name_of(handler) = handler.to_s[/!ruby\/object:([\w:]+)/, 1] || "?"

    def status_of(job)
      return "failed" if job.failed_at
      return "running" if job.locked_at
      return "error" if job.last_error.present?

      (job.run_at && job.run_at < @now - OVERDUE_AFTER) ? "overdue" : "waiting"
    end
  end
end
