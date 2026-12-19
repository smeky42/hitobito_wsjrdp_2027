# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync
  # Cleans up after KEEP: deletes temporary runs and dry runs older than
  # that, the files of the runs that stay, whose plans and counts are kept,
  # and temporary documents of runs that no longer exist. Files and upload
  # folders of runs that no longer exist go at any age. preview counts what
  # call deletes.
  module Purge
    KEEP = 90.days

    Result = Data.define(:runs, :files) do
      def empty? = runs.zero? && files.zero?
    end

    # The runs that exist. A run is saved before its first file, so a run
    # that is not in the list but has a file is asked for again.
    class RunIds
      def initialize = @ids = WsjrdpSyncRun.ids.to_set

      def include?(id) = @ids.include?(id) || WsjrdpSyncRun.exists?(id)
    end

    def self.preview(now: Time.current)
      before = now - KEEP
      old_runs = old_deletable_runs(before, now).map(&:id).to_set
      run_ids = RunIds.new
      cutoff = before.utc.strftime(Files::STAMP)
      files = Files.stamps.count do |file|
        !run_ids.include?(file[:run_id]) || old_runs.include?(file[:run_id]) || file[:stamp] < cutoff
      end
      gone = old_runs.to_a + Uploads.orphan_folders(run_ids)
      files += gone.sum { |id| Uploads.file_count(id) }
      files += old_documents(before).where.not(subject_type: Uploads::SUBJECT_TYPE, subject_id: gone).count
      Result.new(runs: old_runs.size, files: files)
    end

    def self.call(now: Time.current)
      before = now - KEEP
      runs = old_deletable_runs(before, now)
      deleted = runs.filter_map { |run| destroy(run, now) }
      files = deleted.sum
      run_ids = RunIds.new
      files += Files.purge(before: before) + Files.purge_orphans(run_ids)
      files += Uploads.orphan_folders(run_ids).sum { |id| Uploads.delete!(id) }
      files += Wsjrdp2027::DocumentStore.delete_temporary!(old_documents(before))
      WsjrdpSyncRunPart.joins(:run).where(files_purged_at: nil).where(wsjrdp_sync_runs: {started_at: ...before})
        .update_all(files_purged_at: now)
      Result.new(runs: deleted.size, files: files)
    end

    # A run that stays keeps its documents: it may still become permanent.
    def self.old_documents(before)
      WsjrdpDocument.temporary.where(created_at: ...before)
        .where.not(subject_type: Uploads::SUBJECT_TYPE, subject_id: WsjrdpSyncRun.select(:id))
    end

    def self.old_deletable_runs(before, now)
      kept = WsjrdpDocument.where(subject_type: Uploads::SUBJECT_TYPE).where.not(retention: WsjrdpDocument::TEMPORARY)
      WsjrdpSyncRun.deletable.where(started_at: ...before).where.not(id: kept.select(:subject_id)).to_a
        .select { |run| run.can_be_deleted?(now) }
    end

    # nil for a run that became busy meanwhile.
    def self.destroy(run, now)
      Destroy.call(run, now: now)
    rescue Destroy::Refused
      nil
    end

    private_class_method :old_documents, :old_deletable_runs, :destroy
  end
end
