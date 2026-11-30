# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp::BackgroundJobs do
  let(:now) { Time.zone.parse("2026-11-30 14:00") }
  let(:jobs) { described_class.new(now: now) }

  def queued(run_at, **columns)
    MossSupplierCompletionJob.new("record.json", 2).enqueue!(run_at: run_at).tap { |job| job.update_columns(columns) if columns.any? }
  end

  it "reads each queued job with its class, parameters and status" do
    Delayed::Job.delete_all
    queued(now + 1.minute)
    queued(now - 10.minutes)
    queued(now, locked_at: now)
    queued(now, last_error: "no answer in time")
    queued(now, failed_at: now)
    Delayed::Job.create!(handler: "--- !ruby/object:GoneJob {}\n", run_at: now + 1.hour)

    expect(jobs.queued.map(&:status)).to eq(%w[overdue running error failed waiting waiting])
    expect(jobs.queued.first).to have_attributes(job: "MossSupplierCompletionJob",
      parameters: {record_name: "record.json", run: 2})
    expect(jobs.queued.last.job).to eq("GoneJob")
    expect(jobs.counts).to eq("waiting" => 2, "overdue" => 1, "running" => 1, "error" => 1, "failed" => 1)
    expect(jobs.most_overdue.run_at).to eq(now - 10.minutes)
  end

  it "reads the logged runs, newest first, with their duration" do
    BackgroundJobLogEntry.create!(job_id: 1, job_name: "A", started_at: now - 1.hour, finished_at: now - 1.hour + 2,
      attempt: 0, status: "success", payload: {"outcome" => "created"})
    BackgroundJobLogEntry.create!(job_id: 2, job_name: "B", started_at: now, attempt: 0, status: "error")

    expect(jobs.history.map(&:job)).to eq(%w[B A])
    expect(jobs.history.last).to have_attributes(duration: 2, payload: {"outcome" => "created"})
  end
end
