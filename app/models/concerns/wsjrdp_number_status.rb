# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Whether a number is in use: active (offered in selection menus),
# deactivated (in Moss) or deleted (in DATEV or Moss, kept in Hitobito).
module WsjrdpNumberStatus
  extend ActiveSupport::Concern

  STATUS_ACTIVE = "active"
  STATUS_DEACTIVATED = "deactivated"
  STATUS_DELETED = "deleted"
  STATUSES = [STATUS_ACTIVE, STATUS_DEACTIVATED, STATUS_DELETED].freeze

  included do
    enum :status, STATUSES.index_with(&:itself), validate: true
  end
end
