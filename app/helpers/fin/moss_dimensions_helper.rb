# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The cells of the Moss dimensions list (Fin::MossDimensionsColumns) and of a
# dimension's items (Fin::MossDimensionItemsColumns), and the formatters of a
# dimension's detail (fin_format_moss_dimension_<attr>).
module Fin::MossDimensionsHelper
  def moss_dimensions_table_columns
    cells = {
      "name" => ->(dimension) { moss_org_name_cell(dimension) },
      "status" => ->(dimension) { moss_org_status_label(dimension.status) },
      "item_count" => ->(dimension) { dimension.item_count },
      "number_model" => ->(dimension) { moss_dimension_number_label(dimension) },
      "last_seen_at" => ->(dimension) { fin_date_time_or_dash(dimension.last_seen_at) },
      "comment" => ->(dimension) { dimension.comment },
      "moss_name" => ->(dimension) { dimension.name }
    }
    Fin::MossDimensionsColumns::COLUMNS.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end

  def moss_dimension_items_table_columns
    cells = {
      "code" => ->(item) { item.code },
      "name" => ->(item) { moss_dimension_item_name_cell(item) },
      "status" => ->(item) { moss_org_status_label(item.moss_status) },
      "last_seen_at" => ->(item) { fin_date_time_or_dash(item.last_seen_at) }
    }
    Fin::MossDimensionItemsColumns::COLUMNS.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end

  # "Kostenstellen" or "Sphären"; nil for a dimension without numbers.
  def moss_dimension_number_label(dimension) = dimension.number_model_class&.model_name&.human(count: 2)

  # The page with the numbers its items own; only the cost centers have one.
  def moss_dimension_numbers_path(dimension)
    cost_centers_path if dimension.number_model_class == WsjrdpCostCenter && can?(:show, WsjrdpCostCenter)
  end

  def fin_format_moss_dimension_moss_status(dimension) = moss_org_status_with_raw(dimension)

  def fin_format_moss_dimension_number_model(dimension)
    label = moss_dimension_number_label(dimension) or return
    path = moss_dimension_numbers_path(dimension)
    path ? moss_org_link_with_newtab(label, path) : label
  end

  # Moss sends 1970-01-01 for the two dimensions it fixes.
  %i[moss_created_at moss_updated_at].each do |attr|
    define_method(:"fin_format_moss_dimension_#{attr}") do |dimension|
      time = dimension.public_send(attr)
      fin_date_time(time) unless time.nil? || time.to_i.zero?
    end
  end

  def fin_format_moss_dimension_moss_dimension_uuid(dimension) = moss_org_uuid(dimension.moss_dimension_uuid)

  def fin_format_moss_dimension_moss_organisation_uuid(dimension) = moss_org_uuid(dimension.moss_organisation_uuid)

  def fin_format_moss_dimension_comment(dimension)
    dimension.comment.presence && simple_format(dimension.comment)
  end

  private

  def moss_dimension_item_name_cell(item)
    badge = content_tag(:span, "entfernt", class: "badge text-bg-secondary ms-1") if item.removed_from_moss?
    safe_join([item.name, badge].compact)
  end
end
