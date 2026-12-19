# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync
  # Deletes a temporary run or a dry run with everything it left: its files
  # and uploads first, then its parts and the run. A run stops in "deleting"
  # when that breaks off; deleting it again finishes the job. Returns how
  # many files were deleted.
  module Destroy
    class Refused < StandardError; end

    def self.call(run, now: Time.current)
      claim(run, now)
      files = Files.delete_run(run.id) + Uploads.delete!(run.id)
      ActiveRecord::Base.transaction do
        deleted = WsjrdpSyncRun.where(id: run.id).where.not(lifecycle: WsjrdpSyncRun::PERMANENT).delete_all
        WsjrdpSyncRunPart.where(run_id: run.id).delete_all if deleted.positive?
      end
      files
    end

    def self.claim(run, now)
      run.with_lock do
        raise Refused, "run #{run.id} cannot be deleted" unless run.can_be_deleted?(now)
        raise Refused, "run #{run.id} has permanent documents" if run.documents.where.not(retention: WsjrdpDocument::TEMPORARY).exists?

        run.update!(status: WsjrdpSyncRun::DELETING, progress_deadline_at: Deadline.from(now))
      end
    end
    private_class_method :claim
  end
end
