# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync
  # Writes the parts still to write, in order, each in its own transaction
  # and planned again first. A new digest makes the part stale, an error
  # fails it; either stops the run. Calling again goes on, skipping what
  # depends on a failed part.
  class Apply
    class Refused < StandardError
      attr_reader :code

      def initialize(code)
        @code = code
        super(code.to_s)
      end
    end

    # Another run already wrote the part with data fetched later.
    class NewerWritten < StandardError; end

    # Another writer held the data too long; the part stays as it was.
    class LockTimeout < StandardError; end

    LOCK_TIMEOUT_SECONDS = 15

    # expected_digest: the run's plan_digest as the caller saw it; the run is
    # refused if its plans have changed since.
    def initialize(run, actor:, confirmed:, warnings_confirmed:, expected_digest: nil, now: Time.current)
      @run = run
      @actor = actor
      @expected_digest = expected_digest
      @confirmed = confirmed
      @warnings_confirmed = warnings_confirmed
      @now = now
    end

    def call
      claim
      status = WsjrdpSyncRun::STOPPED
      error = nil
      begin
        Timing.record(@run, "apply") { status = write_parts }
      rescue Superseded
        return @run
      rescue LockTimeout => e
        error = e.message
      rescue => e # never leave the run "applying"
        error = Wsjrdp::Sync.error_text(e)
      end
      finish(status: status, error_message: error, finished_at: (Time.current unless status == WsjrdpSyncRun::STOPPED),
        stats: Stats.sum(@run.parts.reload.map(&:modified_rows)).to_stats)
      @run
    end

    private

    # Takes the run for this request, or refuses.
    def claim
      @run.with_lock do
        raise Refused, :dry_run if @run.dry_run?
        raise Refused, :not_open unless @run.open?
        raise Refused, :not_confirmed unless @confirmed
        raise Refused, :changed if @expected_digest && @expected_digest != @run.plan_digest
        warnings = @run.warnings?
        raise Refused, :warnings_not_confirmed if warnings && !@warnings_confirmed

        @run.update!(status: WsjrdpSyncRun::APPLYING, error_message: nil, confirmed_by: @actor, confirmed_at: @now,
          progress_deadline_at: Deadline.from,
          **(warnings ? {warnings_confirmed_by: @actor, warnings_confirmed_at: @now} : {}))
      end
    end

    # Only while the run is still this request's: a cancel or delete wins.
    def finish(**attributes)
      WsjrdpSyncRun.transaction do
        status = WsjrdpSyncRun.lock.where(id: @run.id).pick(:status)
        @run.update!(**attributes) if status == WsjrdpSyncRun::APPLYING
      end
    end

    # {part key => data} of every part whose files are still there.
    def data
      @run.parts.each_with_object({}) do |part, data|
        data[part.part_key] = Files.data(part.files) if part.files_purged_at.nil? && part.files.any?
      rescue Files::Missing
        nil
      end
    end

    # The run's status once every part still to write was tried.
    def write_parts
      context = Context.new(data: data, now: @now, actor: @actor)
      blocked = Set.new
      @run.parts.reload.each do |part|
        if [WsjrdpSyncRunPart::FAILED, WsjrdpSyncRunPart::SKIPPED].include?(part.status)
          blocked << part.part_key
        elsif part.writable?
          next skip(part, blocked) if part.part_class.depends_on.any? { |key| blocked.include?(key) }
          return WsjrdpSyncRun::STOPPED unless write(part, context)

          Deadline.progress(@run)
        end
      end
      done = @run.parts.reload.all? { |part| part.status == WsjrdpSyncRunPart::APPLIED }
      done ? WsjrdpSyncRun::APPLIED : WsjrdpSyncRun::PARTLY_APPLIED
    end

    # True when written; the state goes with the data.
    def write(part, context)
      stale = nil
      handler = part.part_class.new(context)
      Timing.record(part, "apply") do |timing|
        ActiveRecord::Base.transaction do
          ActiveRecord::Base.connection.execute("SET LOCAL lock_timeout = '#{LOCK_TIMEOUT_SECONDS}s'")
          part.part_class.lock_keys.sort.each { |key| lock(key) }
          raise NewerWritten, I18n.t("fin.sync.run.newer_written") if newer_written?(part)

          data = context.data_of(part.part_key) || raise(Files::Missing, "the files of the part are gone")
          plan = handler.plan(data)
          if plan.digest == part.plan_digest
            @run.make_permanent!(while_status: WsjrdpSyncRun::APPLYING)
            stats = handler.apply(data, plan)
            part.update!(status: WsjrdpSyncRunPart::APPLIED, applied_at: Time.current, error_message: nil, stats: stats.to_stats)
          else
            stale = plan
            timing["status"] = Timing::STALE
            raise ActiveRecord::Rollback
          end
        end
      end
      return mark_stale(part, stale) if stale

      part.save! # the timing
      handler.applied
      true
    rescue Superseded
      raise
    rescue ActiveRecord::LockWaitTimeout, ActiveRecord::Deadlocked => e
      Rails.logger.warn("sync part #{part.part_key} of run #{@run.id} waited in vain: #{e.class}: #{e.message}")
      raise LockTimeout, I18n.t("fin.sync.run.lock_timeout")
    rescue => e
      Rails.logger.error("sync part #{part.part_key} of run #{@run.id} failed: #{e.class}: #{e.message}")
      part.update!(status: WsjrdpSyncRunPart::FAILED,
        error_message: e.is_a?(NewerWritten) ? e.message : Wsjrdp::Sync.error_text(e))
      false
    end

    # One run at a time writes a part, until its transaction ends.
    def lock(key)
      connection = ActiveRecord::Base.connection
      connection.execute("SELECT pg_advisory_xact_lock(hashtext(#{connection.quote(key)}))")
    end

    # Whether another run wrote this part with newer data.
    def newer_written?(part)
      WsjrdpSyncRunPart.where(part_key: part.part_key, status: WsjrdpSyncRunPart::APPLIED)
        .where(fetch_started_at: part.fetch_started_at..).where.not(id: part.id).exists?
    end

    def mark_stale(part, plan)
      part.update!(status: WsjrdpSyncRunPart::STALE, plan: plan.to_h, plan_digest: plan.digest, counts: plan.counts)
      false
    end

    def skip(part, blocked)
      part.update!(status: WsjrdpSyncRunPart::SKIPPED)
      blocked << part.part_key
    end
  end
end
