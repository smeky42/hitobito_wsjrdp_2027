# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Asks Moss again for the creditor number of a supplier created from a
# person's page (Wsjrdp2027::MossSupplierCompletion), each run a single read;
# while there is none, it enqueues its next run after a growing pause. A
# queued run waits in delayed_jobs, so it survives a restart.
class MossSupplierCompletionJob < BaseJob
  # The pause before each further run.
  PAUSES = [30.seconds, 1.minute, 2.minutes, 4.minutes, 8.minutes, 16.minutes, 32.minutes].freeze

  self.parameters = [:record_name, :run]
  # Each run shows in Einstellungen › Hintergrund-Jobs.
  self.use_background_job_logging = true

  def self.start(record) = new(record.name, 0).schedule

  def initialize(record_name, run)
    super()
    @record_name = record_name
    @run = run
  end

  def perform
    set_locale
    record = Wsjrdp2027::MossWriteRecord.named(@record_name)
    return unless record&.open?

    # The person who started it may be gone since; the read needs nobody.
    actor = Person.find_by(id: record.content["actor_id"])
    @result = Wsjrdp2027::MossSupplierCompletion.new(record, actor: actor, by: "job").call
    self.class.new(@record_name, @run + 1).schedule if @result.outcome == "waiting"
  end

  # What the run log keeps of a run.
  def log_results
    {record: @record_name, run: @run, outcome: @result&.outcome, account: @result&.account&.number,
     message: @result&.message}.compact
  end

  # Enqueues this run after its pause; after the last one, the record says
  # the job has given up and the sync or the button take over.
  def schedule
    record = Wsjrdp2027::MossWriteRecord.named(@record_name)
    return unless record

    pause = PAUSES[@run]
    return note(record, "given_up_at" => Time.now.utc.iso8601(3)) unless pause

    run_at = pause.from_now
    note(record, "run" => @run + 1, "next_at" => run_at.utc.iso8601(3))
    enqueue!(run_at: run_at)
  end

  private

  def note(record, background) = record.with_lock { record.update("background" => background) }
end
