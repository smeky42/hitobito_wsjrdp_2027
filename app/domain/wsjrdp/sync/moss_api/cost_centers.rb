# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync::MossApi
  # The items of the cost center dimension into moss_dimension_items; they
  # own the numbers of wsjrdp_cost_centers.
  class CostCenters < MasterPart
    self.key = "moss_api.master_data.cost_centers"
    self.path = "v1/dimensions/#{MossDimension::COST_CENTER_UUID}/items"
    self.model = MossDimensionItem
    self.uuid_column = "moss_dimension_item_uuid"
    self.number_model = WsjrdpCostCenter
    self.sort_orders = %w[name -update_time].freeze

    def self.dimension_uuid = MossDimension::COST_CENTER_UUID

    private

    def relation = model.where(moss_dimension_uuid: self.class.dimension_uuid)

    def more_attributes(_record) = {moss_dimension_uuid: self.class.dimension_uuid}
  end
end
