# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# "Dimensionen", a Moss tab (/fin/moss/dimensions): the dimensions in Moss
# with their items. See Fin::MossOrganisationController for the list, the page
# and the edit page.
class Fin::MossDimensionsController < Fin::MossOrganisationController
  self.model_class = MossDimension
  self.row_id_prefix = "mdim"
  self.page_frame_prefix = "mdimpage"
  self.editable_attrs = %i[name_override comment].freeze

  COLUMNS = Fin::MossDimensionsColumns::COLUMNS
  POLICY = list_policy(COLUMNS, Fin::MossDimensionsFilterSchema)
  ITEMS_POLICY = nested_policy("i", Fin::MossDimensionItemsColumns::COLUMNS, Fin::MossDimensionItemsFilterSchema,
    sort: "code")

  helper_method :dimension_items

  def dimension_items
    @dimension_items ||= filtered_rows(ITEMS_POLICY, Fin::MossDimensionItemsColumns::COLUMNS,
      MossDimensionItem.where(moss_dimension_uuid: entry.moss_dimension_uuid), [])
  end

  def apply_items = apply_nested(ITEMS_POLICY)

  private

  def list_source = Fin::MossDimensionsColumns.with_counts
end
