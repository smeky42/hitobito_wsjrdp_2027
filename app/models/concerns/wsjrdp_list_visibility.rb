# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Whether a record stands in its list: by the list's own rule (auto), always
# (visible) or never (hidden).
module WsjrdpListVisibility
  extend ActiveSupport::Concern

  VALUES = %w[auto visible hidden].freeze

  included do
    validates :visibility, inclusion: {in: VALUES}
  end
end
