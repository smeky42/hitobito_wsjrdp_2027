# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027::StageMarker
  PRODUCTION = "production"
  LABELS = {"development" => "DEV"}.freeze
  ICON_SUFFIXES = {PRODUCTION => "", "development" => "-development"}.freeze
  OTHER_ICON_SUFFIX = "-staging"

  module_function

  def marked?(stage = current) = stage != PRODUCTION

  def application_name(name, stage = current)
    return name unless marked?(stage)

    "[#{LABELS.fetch(stage, stage.upcase)}] #{name}"
  end

  def icon_suffix(stage = current) = ICON_SUFFIXES.fetch(stage, OTHER_ICON_SUFFIX)

  def current = Wsjrdp2027::ServiceTokenHmacKeys.stage
end
