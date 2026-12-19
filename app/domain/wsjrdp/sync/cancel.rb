# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync
  # Ends a run that has not finished: the parts not yet written are skipped.
  # A starting or applying run whose request died (its progress deadline has
  # passed) may be cancelled too. Returns whether it was cancelled.
  module Cancel
    def self.call(run)
      run.with_lock do
        if run.can_be_cancelled?
          run.parts.select(&:writable?).each { |part| part.update!(status: WsjrdpSyncRunPart::SKIPPED) }
          run.update!(status: WsjrdpSyncRun::CANCELLED, finished_at: Time.current)
        end
      end
      run.cancelled?
    end
  end
end
