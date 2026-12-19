# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027::WebpackHelper
  # The wagon's icons have other names than the core's favicon.ico.
  def wagon_favicon_pack_tag(_name, **options)
    suffix = Wsjrdp2027::StageMarker.icon_suffix
    safe_join([
      super("wsjrdp-favicon#{suffix}.ico", **options),
      super("wsjrdp-apple-touch-icon#{suffix}.png", rel: "apple-touch-icon", type: "image/png")
    ], "\n")
  end
end
