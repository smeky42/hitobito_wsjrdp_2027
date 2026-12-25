# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossApi
  # The items of every dimension besides cost centers and cost carriers into
  # moss_dimension_items; they own no numbers. Only the items of active
  # dimensions are read, so those of a deleted dimension count as removed.
  class DimensionItems < ListPart
    self.key = "moss_api.master_data.dimension_items"
    self.depends_on = [Dimensions.key].freeze
    self.model = MossDimensionItem
    self.uuid_column = "moss_dimension_item_uuid"
    self.sort_orders = %w[name -update_time].freeze
    self.extra_statuses = %w[DEACTIVATED DELETED].freeze

    def self.data_name = "dimension-items"

    def fetch(client)
      lists = active_dimensions.map { |dimension| read(client, "v1/dimensions/#{dimension["id"]}/items") }
      totals = lists.pluck(:total)
      list_data(records: lists.flat_map { |list| list[:records] }, total: (totals.sum if totals.all?),
        passes: lists.sum { |list| list[:passes] })
    end

    private

    def relation = model.other_dimensions

    def dimensions = Array(context.data_of(Dimensions.key)&.fetch(Dimensions.data_name))

    def active_dimensions
      dimensions.select { |dimension| dimension["status"] == MossDimension::STATUS_ACTIVE }
        .reject { |dimension| MossDimension::FIXED_UUIDS.include?(dimension["id"]) }
    end

    def attributes(record)
      {moss_dimension_item_uuid: record["id"], moss_dimension_uuid: record["dimensionId"],
       moss_organisation_uuid: record["organisationId"], code: record["code"], name: text(record["name"]),
       moss_status: record["status"], moss_created_at: instant(record["createTime"]),
       moss_updated_at: instant(record["updateTime"])}
    end

    def label(record)
      item = [record["code"], record["name"]].compact_blank.join(" ").presence || record["moss_dimension_item_uuid"]
      [dimension_names[record["moss_dimension_uuid"]], item].compact_blank.join(": ")
    end

    def dimension_names = @dimension_names ||= dimensions.to_h { |dimension| [dimension["id"], text(dimension["name"])] }
  end
end
