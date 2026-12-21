# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync::MossApi
  # The items of the cost carrier dimension into moss_dimension_items; they
  # own the numbers of wsjrdp_spheres.
  class Spheres < CostCenters
    self.key = "moss_api.master_data.spheres"
    self.path = "v1/dimensions/#{MossDimension::COST_CARRIER_UUID}/items"
    self.number_model = WsjrdpSphere

    def self.dimension_uuid = MossDimension::COST_CARRIER_UUID
  end
end
