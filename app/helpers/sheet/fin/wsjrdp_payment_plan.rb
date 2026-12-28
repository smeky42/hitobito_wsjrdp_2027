# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Sheet
  class Fin::Fees < Base
    class Fin::WsjrdpPaymentPlan < Base
      self.parent_sheet = Sheet::Fin::Fees

      def title
        payment_mode = entry.single_payment ? "Einmalzahlung" : "Raten"
        "Ratenplan #{[entry.wsjrdp_role, payment_mode, entry.payment_method_display].compact.join(" · ")}"
      end
    end
  end
end
