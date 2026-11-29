# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Sheet
  class Fin::Reconciliation < Base
    # Renders under the Abstimmung sheet with its tabs.
    class Fin::PersonalAccountPerson < Base
      self.parent_sheet = Sheet::Fin::Reconciliation

      def title
        I18n.t("fin.tabs.personal_account_people")
      end
    end
  end
end
