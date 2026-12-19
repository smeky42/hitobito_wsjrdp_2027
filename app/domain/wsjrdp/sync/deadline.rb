# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync
  # The progress deadline of a run: a starting or applying run that has not
  # moved on by then counts as stuck and may be cancelled or deleted. It is
  # set when the run starts or is applied, and by default moved on by every
  # part fetched, planned or applied.
  module Deadline
    def self.timeout = settings.fetch(:progress_timeout_minutes, 10).to_i.minutes

    def self.moves_per_part? = settings.fetch(:deadline_moves_per_part, true)

    def self.from(now = Time.current) = now + timeout

    def self.set(run, now = Time.current)
      run.update_columns(progress_deadline_at: from(now), updated_at: now)
    end

    # After a part: moves the deadline on, unless that is switched off.
    def self.progress(run, now = Time.current)
      moves_per_part? ? set(run, now) : run.touch
    end

    def self.settings = Settings.sync.to_h
  end
end
