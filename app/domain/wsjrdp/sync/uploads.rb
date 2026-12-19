# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync
  # The files a run was started with, kept as documents of the run in their
  # own folder, sync/run/<id>/ under the upload root. They stay temporary
  # until the run becomes permanent, and are deleted with a temporary run or
  # a dry run.
  module Uploads
    KEY = "sync_upload"
    SUBJECT_TYPE = "WsjrdpSyncRun"
    READABLE_BY = %w[finance].freeze

    # Stores one file as a temporary document of the run; kind says what
    # the file is (its secondary key).
    def self.store!(run, io, filename:, kind:, origin:, by: nil, service_token: nil)
      Wsjrdp2027::DocumentStore.store!(io, {
        subject: run, key: KEY, secondary_key: kind.to_s, filename: filename, author: by, origin: origin,
        origin_service_token: service_token, retention: WsjrdpDocument::TEMPORARY,
        readable_by: READABLE_BY, writable_by: [], deletable_by: []
      })
    end

    def self.of(run_id) = WsjrdpDocument.where(subject_type: SUBJECT_TYPE, subject_id: run_id)

    def self.root = Wsjrdp2027::DocumentStore.root.join(File.dirname(subject_kind.folder))

    def self.folder(run_id) = Wsjrdp2027::DocumentStore.root.join(subject_kind.folder_for(run_id))

    # In the transaction that makes the run permanent.
    def self.make_permanent!(run_id)
      of(run_id).temporary.update_all(retention: WsjrdpDocument::PERMANENT)
    end

    # Deletes the documents of the run and its folder, with whatever else
    # lies there (an upload a crash cut off). Answers how many files.
    def self.delete!(run_id)
      files = file_count(run_id)
      Wsjrdp2027::DocumentStore.delete_temporary!(of(run_id))
      FileUtils.rm_rf(folder(run_id))
      files
    end

    def self.file_count(run_id)
      folder = folder(run_id)
      Dir.glob("**/*", File::FNM_DOTMATCH, base: folder).count { |name| File.file?(folder.join(name)) }
    end

    # The run ids of folders whose run is gone.
    def self.orphan_folders(run_ids)
      return [] unless File.directory?(root)

      Dir.children(root).select { |name| name.match?(/\A\d+\z/) && !run_ids.include?(name.to_i) }.map(&:to_i)
    end

    def self.subject_kind = Wsjrdp2027::DocumentSubjects.fetch(SUBJECT_TYPE)
  end
end
