# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Prepended to PaperTrail::Version: a person given as author is stored by id,
# not by name, so the log can find and show them.
module Wsjrdp2027::PaperTrail::Version
  def whodunnit=(value)
    super(value.is_a?(::Person) ? value.id : value)
  end
end
