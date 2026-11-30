# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# PaperTrail's RSpec helper switches versioning off before each example only,
# and an example tagged versioning: true leaves it on; a group's shared setup
# (before_all, let_it_be) would then write versions of its records.
RSpec.configure do |config|
  config.before(:context) { PaperTrail.enabled = false }
end
