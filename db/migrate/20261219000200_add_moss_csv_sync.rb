# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

class AddMossCsvSync < ActiveRecord::Migration[7.1]
  STATUS_COMMENT = "planned, applying, stopped, applied, partly_applied, unchanged, failed, cancelled"

  def up
    add_column :moss_users, :has_bank_account, :boolean,
      comment: "CSV user export column `Bankverbindung`; not in the API; NULL is unknown"

    # temporary, dry_run or permanent; only temporary and dry_run runs may be deleted
    add_column :wsjrdp_sync_runs, :lifecycle, :string, null: false, default: "temporary"
    add_column :wsjrdp_sync_runs, :progress_deadline_at, :datetime,
      comment: "a starting or applying run that has not moved on by then counts as stuck"
    # status: starting, planned, applying, stopped, applied, partly_applied,
    # unchanged, failed, cancelled, deleting
    change_column_comment :wsjrdp_sync_runs, :status, from: STATUS_COMMENT, to: nil
    execute <<~SQL
      UPDATE wsjrdp_sync_runs SET lifecycle = 'permanent'
      WHERE status IN ('applied', 'partly_applied', 'unchanged')
         OR EXISTS (SELECT 1 FROM wsjrdp_sync_run_parts
                    WHERE run_id = wsjrdp_sync_runs.id AND status IN ('applied', 'unchanged'))
    SQL

    # permanent or temporary; a temporary document may be deleted with its file
    add_column :wsjrdp_documents, :retention, :string, null: false, default: "permanent"

    execute <<~SQL
      INSERT INTO wsjrdp_document_kinds
        (subject_type, key, secondary_key, label, description, readable_by, position, created_at, updated_at)
      VALUES ('WsjrdpSyncRun', 'sync_upload', 'moss_users', 'Moss-Export: Benutzerliste',
        'Hochgeladen in einen Lauf der Synchronisation (Moss CSV).', ARRAY['finance']::varchar[], 200,
        NOW(), NOW())
      ON CONFLICT (subject_type, key, secondary_key) DO NOTHING
    SQL
  end

  def down
    execute("DELETE FROM wsjrdp_document_kinds WHERE subject_type = 'WsjrdpSyncRun' AND key = 'sync_upload'")
    remove_column :wsjrdp_documents, :retention
    change_column_comment :wsjrdp_sync_runs, :status, from: nil, to: STATUS_COMMENT
    remove_column :wsjrdp_sync_runs, :progress_deadline_at
    remove_column :wsjrdp_sync_runs, :lifecycle
    remove_column :moss_users, :has_bank_account
  end
end
