# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Columns of the Moss dimensions list (/fin/moss/dimensions): one
# MossDimension per row. The list selects `item_count`: the items that are
# neither deactivated nor deleted, as the items table shows them by default.
module Fin::MossDimensionsColumns
  ITEM_COUNT_SQL = "(SELECT COUNT(*) FROM moss_dimension_items i " \
    "WHERE i.moss_dimension_uuid = moss_dimensions.moss_dimension_uuid " \
    "AND (i.moss_status IS NULL OR i.moss_status NOT IN ('#{MossDimensionItem::STATUS_DEACTIVATED}', " \
    "'#{MossDimensionItem::STATUS_DELETED}')))"

  def self.with_counts = MossDimension.select("moss_dimensions.*", "#{ITEM_COUNT_SQL} AS item_count")

  COLUMNS = Wsjrdp::ExpandableTableColumns.define(css_prefix: "mdimcol") do |c|
    c.column key: "name", abbr: "nm", label: "Name", width: "7.5rem", target_width: "18rem", grow: 2,
      truncate: true, sticky: true, sort: "LOWER(moss_dimensions.effective_name)", default: true
    c.column key: "status", abbr: "st", label: "Status", width: "4.75rem", target_width: "7rem", truncate: true,
      sort: "moss_dimensions.moss_status", default: true
    c.column key: "item_count", abbr: "ic", label: "Einträge", short_label: "Anz.",
      header_tooltip: "Einträge, die weder deaktiviert noch gelöscht sind",
      numeric: true, width: "4.75rem", target_width: "6rem", sort: ITEM_COUNT_SQL, sort_first: "desc", default: true
    c.column key: "number_model", abbr: "no", label: "In Hitobito",
      header_tooltip: "Wofür Hitobito die Einträge der Dimension verwendet",
      width: "7rem", truncate: true, mobile: false, sort: "moss_dimensions.number_model", default: true
    c.column key: "comment", abbr: "cm", label: "Kommentar", width: "7rem", target_width: "24rem", grow: 2,
      truncate: true, mobile: false, narrow: false, sort: "LOWER(moss_dimensions.comment)", default: true
    c.column key: "last_seen_at", abbr: "ls", label: "Zuletzt geladen",
      header_tooltip: "Wann ein Abgleich die Dimension zuletzt aus Moss geladen hat",
      width: "9rem", mobile: false, narrow: false, sort: "moss_dimensions.last_seen_at", sort_first: "desc", default: true
    # In the columns menu only.
    c.column key: "moss_name", abbr: "mn", label: "Name in Moss", width: "9rem", target_width: "16rem",
      truncate: true, sort: "LOWER(moss_dimensions.name)"
  end
end
