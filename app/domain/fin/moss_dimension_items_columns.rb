# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Columns of the items table on a Moss dimension's detail: one
# MossDimensionItem per row.
module Fin::MossDimensionItemsColumns
  COLUMNS = Wsjrdp::ExpandableTableColumns.define(css_prefix: "mdicol") do |c|
    c.column key: "code", abbr: "cd", label: "Code", width: "5rem", target_width: "8rem",
      truncate: true, sort: "LOWER(moss_dimension_items.code)", default: true
    c.column key: "name", abbr: "nm", label: "Name", width: "8rem", target_width: "20rem", grow: 2,
      truncate: true, sort: "LOWER(moss_dimension_items.name)", default: true
    c.column key: "status", abbr: "st", label: "Status", width: "6rem", truncate: true, narrow: false,
      sort: "moss_dimension_items.moss_status", default: true
    # In the columns menu only.
    c.column key: "last_seen_at", abbr: "ls", label: "Zuletzt geladen", width: "9rem",
      sort: "moss_dimension_items.last_seen_at", sort_first: "desc"
  end
end
