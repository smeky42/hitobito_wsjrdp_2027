# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Refuses a status the person may not give the number (Fin::NumberStatuses.choosable).
module Fin::NumberStatusChange
  private

  def authorize_status_change!(record, attrs)
    status = attrs[:status]
    return attrs if status.nil? || status == record.status
    raise CanCan::AccessDenied unless Fin::NumberStatuses.choosable(record.status, manage: can?(:admin_finance, record)).include?(status)

    attrs
  end
end
