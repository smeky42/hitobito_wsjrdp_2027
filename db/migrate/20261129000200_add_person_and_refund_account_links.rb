# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

class AddPersonAndRefundAccountLinks < ActiveRecord::Migration[7.1]
  def change
    add_column :wsjrdp_personal_accounts, :represented_person_link_meta, :jsonb, null: false, default: {}

    change_table :wsjrdp_deregistrations, bulk: true do |t|
      t.string :refund_account_number, null: true
      t.string :refund_account_type, null: true
      t.jsonb :refund_account_link_meta, null: false, default: {}
    end
  end
end
