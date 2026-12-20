# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

class AddMossDepartmentStatusAndUserMark < ActiveRecord::Migration[7.1]
  def change
    add_column :moss_departments, :moss_status, :string,
      comment: "DELETED for a department Moss does not list (any more); Moss sends no status"
    reversible do |direction|
      direction.up do
        execute <<~SQL
          UPDATE moss_departments SET moss_status = 'DELETED'
          WHERE moss_removed_at IS NOT NULL
        SQL
      end
    end

    add_column :moss_users, :person_not_needed, :boolean, default: false, null: false,
      comment: "No Hitobito person is expected for the user; set by hand or by the sync"
    change_column_comment :moss_users, :comment, from: "Hitobito's own note on the row; the only field edited here", to: "Hitobito's own note on the row"
  end
end
