# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

class AddNameOverrideToMossDimensions < ActiveRecord::Migration[7.1]
  def change
    add_column :moss_dimensions, :name_override, :string,
      comment: "Name in Hitobito, replaces the Moss name unless blank. Sources: Hitobito"
    add_column :moss_dimensions, :effective_name, :virtual, type: :string, stored: true,
      as: "COALESCE(NULLIF(BTRIM(name_override), ''), name)",
      comment: "Generated: name_override unless blank, else name"
  end
end
