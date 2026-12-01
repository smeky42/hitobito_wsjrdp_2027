# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Prepended to the core's Person::BlockService: the log entry of a block or
# unblock names its author by id, so the log can find and show the person.
module Wsjrdp2027::Person::BlockService
  protected

  def log(event)
    PaperTrail::Version.create(main: @person, item: @person, whodunnit: @current_user&.id, event: event)
  end
end
