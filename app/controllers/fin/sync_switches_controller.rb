# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Switches a mark from a notice of the Synchronisation and answers with the
# mark as it is now.
class Fin::SyncSwitchesController < Fin::FinController
  def update
    switch = Fin::SyncSwitch.fetch(params[:switch])
    record = switch.model.find(params[:id])
    on = params[:on] == "1"
    authorize!(switch.permission, switch.rights_subject(record))
    raise CanCan::AccessDenied unless switch.allowed?(current_ability, record, on)

    switch.change!(record, on)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace_all(helpers.fin_sync_switch_selector(switch, record),
          html: helpers.fin_sync_switch(switch, record))
      end
      format.html { redirect_back_or_to fin_sync_path }
    end
  end
end
