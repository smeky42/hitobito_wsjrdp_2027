# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync
  # Starts a run: fetches every chosen part (dependencies added), keeps
  # the data in files, and plans each part. Writes nothing but the run --
  # unless no part changes anything: then the run ends at once as
  # "unchanged", having only marked the rows Moss returned as seen. A dry
  # run never writes, and can never be applied.
  #
  # With the Moss client this talks to the real Moss API. AI agents (see
  # AGENTS.md): never start a run unless the user explicitly asks for it.
  class Start
    # client: what the parts fetch from, with a transcript of its requests.
    # credential: what the client reads with; credential_source: where it
    # came from (DB, ENV or YAML). prepare: called with the new run before
    # anything is fetched.
    def initialize(source:, selection:, client:, actor:, credential: nil, credential_source: nil, dry_run: false,
      prepare: nil, now: Time.current)
      @source = source.to_s
      @dry_run = dry_run
      @prepare = prepare
      @keys = Wsjrdp::Sync.expand(selection.select { |key| Wsjrdp::Sync.part?(key) })
      @client = client
      @actor = actor
      @credential = credential
      @credential_source = credential_source
      @now = now
    end

    def call
      raise ArgumentError, "no part chosen" if @keys.empty?

      @run = create_run
      @prepare&.call(@run)
      unchanged = Timing.record(@run, "start") do
        context = Context.new(data: {}, now: @now, actor: @actor)
        records = @keys.each_with_index.map { |key, position| fetch(key, position, context) }
        records.each { |record| plan(record, context) }
        records.all? { |record| record.status == WsjrdpSyncRunPart::PLANNED && record.counts.empty? } &&
          (@dry_run || mark_seen(records, context))
      end
      finish(status: unchanged ? WsjrdpSyncRun::UNCHANGED : WsjrdpSyncRun::PLANNED, error_message: nil,
        finished_at: (Time.current if unchanged))
    rescue => e
      raise unless @run

      failed(e)
    end

    private

    def create_run
      WsjrdpSyncRun.create!(source: @source, credential_source: @credential_source, credential_kind: @credential&.kind&.name,
        account_key: @credential&.account_key, credential_id: @credential&.version_id, selected_parts: @keys,
        status: WsjrdpSyncRun::STARTING, started_at: @now, started_by: @actor, progress_deadline_at: Deadline.from)
    end

    # Ends the start, unless the run was cancelled or deleted meanwhile.
    def finish(**attributes)
      lifecycle = @dry_run ? {lifecycle: WsjrdpSyncRun::DRY_RUN} : {}
      WsjrdpSyncRun.transaction do
        status = WsjrdpSyncRun.lock.where(id: @run.id).pick(:status)
        @run.update!(**attributes, **lifecycle) if status == WsjrdpSyncRun::STARTING
      end
      @run
    end

    # The data goes into the context, so the parts after it see it.
    def fetch(key, position, context)
      @started = Time.current
      @first = transcript.exchanges.size
      @current = @run.parts.create!(part_key: key, position: position, status: WsjrdpSyncRunPart::FAILED,
        fetch_started_at: @started)
      data = context.data
      files = Timing.record(@current, "fetch") do
        data[key] = Wsjrdp::Sync.part(key).new(context).fetch(@client).as_json
        data[key].map { |name, value| Files.write(@run, key, "#{Files::DATA_PREFIX}#{name}", value) }
      end
      @current.update!(files: files << meta(key, data[key]))
      Deadline.progress(@run)
      @current
    end

    # The part that failed keeps the error (and, when the fetch failed, a
    # meta file with what was asked); the others are skipped.
    def failed(error)
      message = (error.is_a?(Wsjrdp::Moss::Error) || error.is_a?(InputError)) ? error.message : Wsjrdp::Sync.error_text(error)
      Rails.logger.error("sync run #{@run.id} failed: #{message}")
      @run.parts.where.not(id: @current&.id).update_all(status: WsjrdpSyncRunPart::SKIPPED)
      @current&.update!(status: WsjrdpSyncRunPart::FAILED, error_message: message,
        files: @current.files.presence || [meta(@current.part_key, nil, error_message: message)])
      finish(status: WsjrdpSyncRun::FAILED, error_message: message, finished_at: Time.current)
    end

    # A PartError fails this part only; the others go on.
    def plan(record, context)
      @current = record
      plan = Timing.record(record, "plan") { Wsjrdp::Sync.part(record.part_key).new(context).plan(context.data_of(record.part_key)) }
      record.update!(status: WsjrdpSyncRunPart::PLANNED, error_message: nil, plan: plan.to_h, plan_digest: plan.digest,
        counts: plan.counts)
      Deadline.progress(@run)
    rescue PartError => e
      record.update!(status: WsjrdpSyncRunPart::FAILED, error_message: e.message.truncate(1000))
    end

    # Nothing to change: applying the empty plans only marks the rows seen.
    def mark_seen(records, context)
      handlers = ActiveRecord::Base.transaction do
        @run.make_permanent!(while_status: WsjrdpSyncRun::STARTING)
        records.map do |record|
          @current = record
          Wsjrdp::Sync.part(record.part_key).new(context).tap do |handler|
            handler.apply(context.data_of(record.part_key), record.plan_object)
            record.update!(status: WsjrdpSyncRunPart::UNCHANGED)
          end
        end
      end
      handlers.each(&:applied)
      true
    end

    # The meta file: what was asked and answered, the secrets cut out.
    # "requests" keeps every request body in full: check what it carries
    # (e.g. personal data) whenever a part is added or much changed.
    def meta(key, content, error_message: nil)
      Files.write(@run, key, Files::META, {
        "run_id" => @run.id, "part_key" => key, "source" => @source, "account_key" => @credential&.account_key,
        "fetch_started_at" => @started.utc.iso8601(3), "fetch_finished_at" => Time.current.utc.iso8601(3),
        "records" => content&.transform_values { |value| value.is_a?(Array) ? value.size : nil },
        "error_message" => error_message, "requests" => transcript.exchanges.drop(@first).map(&:to_h)
      }.compact.as_json)
    end

    def transcript = @client.transcript
  end
end
