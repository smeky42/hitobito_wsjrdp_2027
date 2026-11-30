# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe BackgroundJobsHelper do
  it "writes an interval in its largest whole unit, and nothing for a job that does not recur" do
    expect([1.day, 1.hour, 15.minutes, 90.seconds, nil].map { |seconds| helper.background_job_interval(seconds) })
      .to eq(["1 d", "1 h", "15 min", "90 s", nil])
  end

  it "says how long until a run, or how long it is overdue, in its two largest units" do
    now = Time.zone.parse("2026-11-30 14:00")

    expect([now + 45.seconds, now + 65.minutes, now + 2.days + 3.hours + 4.minutes, now - 3.minutes]
      .map { |time| helper.background_job_until(time, now: now) })
      .to eq(["in 45 s", "in 1 h 5 min", "in 2 d 3 h", "3 min überfällig"]
        .map { |text| %(<div class="text-muted small">#{text}</div>) })
  end
end
