# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Column definitions of the tables of the reconciliation page of personal
# accounts and people: one account with its person per row, array-backed.
module Fin::PersonalAccountPeopleColumns
  # The merge key of number and name: one cell, a sortable header each.
  ACCOUNT = "Kreditor"

  COLUMNS = Wsjrdp::ExpandableTableColumns.define(css_prefix: "papcol") do |c|
    c.column key: "match", abbr: "mt", label: "IBAN-Abgleich", width: "8rem",
      header_tooltip: "Wo die IBAN des Kreditors bei der Person steht: im SEPA-Mandat " \
                      "oder beim Rückzahlungskonto der Abmeldung",
      sort: ->(row) { row.iban_match? ? 0 : 1 }, default: true
    c.column key: "account", abbr: "ac", label: "Kreditor", merge: ACCOUNT, width: "4.5rem",
      tabular_nums: true, sort: ->(row) { row.account.number.to_i }, default: true
    c.column key: "name", abbr: "nm", label: "Name", merge: ACCOUNT, width: "5.75rem", target_width: "6rem",
      grow: 1, tabular_nums: true, sort: ->(row) { Fin::PersonalAccountPeopleColumns.natural_key(row.account.name) },
      default: true
    c.merge_header ACCOUNT, [{cells: %w[account name], flow: true, justify: "start"}]
    c.column key: "iban", abbr: "ib", label: "IBAN", width: "15rem", tabular_nums: true,
      sort: ->(row) { row.account.bank_details&.iban.to_s }, default: true
    c.column key: "bank", abbr: "bk", label: "Abweichung", width: "14rem", target_width: "24rem", grow: 3,
      sort: ->(row) { row.bank_deviations.keys.join(" ") }
    c.column key: "person", abbr: "ps", label: "Person", width: "11rem", target_width: "18rem", grow: 3,
      truncate: true, sort: ->(row) { row.person.to_s.downcase }, default: true
    c.column key: "status", abbr: "st", label: "Status", width: "7rem", grow: 1,
      sort: ->(row) { row.person.status.to_s }, default: true
    c.column key: "linked", abbr: "lk", label: "Verknüpft", width: "8rem", target_width: "16rem", grow: 1,
      truncate: true,
      sort: ->(row) { row.account.represented_person_link_meta.to_h["created_at"].to_s }, sort_first: "desc"
    c.column key: "moss", abbr: "ms", label: "Moss", group: "Buchungen", numeric: true, width: "4.5rem",
      sort: ->(row) { row.moss_count }, sort_first: "desc", default: true
    c.column key: "datev", abbr: "dv", label: "DATEV", group: "Buchungen", numeric: true, width: "4.5rem",
      sort: ->(row) { row.account.booking_count }, sort_first: "desc", default: true
  end

  def self.sort_lambdas = COLUMNS.sort_expressions

  # "TN 144" before "TN 1023": digit runs compare as numbers.
  def self.natural_key(text)
    text.to_s.downcase.scan(/\d+|\D+/).map { |part| part.match?(/\A\d/) ? [0, part.to_i] : [1, part] }
  end
end
