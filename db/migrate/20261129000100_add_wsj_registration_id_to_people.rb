# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# We pull the following data from the WSJ Registration Portal:
# - RegistrationNumber (dedicated database column): registration number
#   displayed in the portal, can be searched for.
# - RegistrationId (in jamboree_data JSON): needed for cancellation.
# - RegistrationIdentifier (in jamboree_data JSON): needed for updating
#   registrations.
# - We also store the timestamp of the last export in the jamboree_data JSON.

class AddWsjRegistrationIdToPeople < ActiveRecord::Migration[7.1]
  def change
    add_column :people, :wsj_registration_number, :integer
  end
end
