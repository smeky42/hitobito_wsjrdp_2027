# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The model half of the Kostenstellen detail (fin/cost_centers/_detail): one
# formatter per field of a WsjrdpCostCenter that shows more than its stored
# value, found by the name rule of Fin::AttrFormatHelper
# (fin_format_wsjrdp_cost_center_<attr>).
#
# The labels of the fields live in
# de.activerecord.attributes.wsjrdp_cost_center; a field without a formatter
# takes the finance type rules of Fin::AttrFormatHelper -- which is why the
# number, the two names and the two texts need none.
#
# The budgets are decimals in the base currency (expense budgets, stored
# positive -- WsjrdpBudgetable) and are shown in the money format of the
# Finanzen lists, sign included. A decimal that is not named `*_amount` does not
# reach the money type rule, so each of them carries a formatter of its own.
module Fin::CostCentersHelper
  # The four yearly budgets, defined off the concern's own year range, so the
  # set of formatters cannot drift from WsjrdpBudgetable::BUDGET_YEARS. The
  # names are the ones the lookup asks for:
  # fin_format_wsjrdp_cost_center_budget_2025 ... _budget_2028.
  WsjrdpBudgetable::BUDGET_YEARS.each do |year|
    define_method(:"fin_format_wsjrdp_cost_center_budget_#{year}") do |cost_center|
      fin_money(cost_center.budget_for(year))
    end
  end

  # The manager of the Moss item that owns the number: a link to the person,
  # with the new-tab companion icon of the finance rows, else the name Moss
  # gives.
  def fin_format_wsjrdp_cost_center_manager(cost_center)
    item = cost_center.owner or return
    item.manager ? assoc_link_with_newtab(item.manager) : item.manager_name
  end

  # The person search for the manager of the owner item. An emptied name
  # removes the manager.
  def fin_cost_center_manager_input(f, _row)
    manager = f.object.owner&.manager
    safe_join([hidden_field_tag("#{f.object_name}[manager_person_id]", manager&.id, id: "#{f.object_name}_manager_person_id"),
      text_field_tag(:manager_name, manager&.to_s, id: "#{f.object_name}_manager_name",
        class: "form-control form-control-sm", placeholder: t("global.search.placeholder_person"),
        data: {provide: "entity", id_field: "#{f.object_name}_manager_person_id",
               no_results_message: t("global.no_list_entries"), url: query_people_path})])
  end

  # The total budget somebody set by hand for the whole period.
  def fin_format_wsjrdp_cost_center_explicit_total_budget(cost_center)
    fin_money(cost_center.explicit_total_budget)
  end

  # Whether this cost center is a unit's OWN -- ja / nein, the two words every
  # yes/no field of the Buchhaltung pages is written with. The flag is nullable
  # and defaults to false, so an unanswered cost center reads "nein".
  def fin_unit_cost_center_label(flag) = flag ? "ja" : "nein"

  def fin_format_wsjrdp_cost_center_is_unit_cost_center(cost_center)
    fin_unit_cost_center_label(cost_center.is_unit_cost_center)
  end

  # The views of the Kostenstellen list (WsjrdpCostCenter::VIEWS): the label of
  # its segment, the words under a detail's "Buchungen" heading, and the
  # bookings filter attribute its "open in the bookings view" link uses.
  COST_CENTER_VIEWS = {
    "primary" => {label: "Primär", note: "nach Kostenstelle", filter: "cost_center"},
    "secondary" => {label: "Sekundär", note: "nach sekundärer Kostenstelle", filter: "secondary_cost_center"},
    "any" => {label: "Primär o. sekundär", note: "nach Kostenstelle oder sekundärer Kostenstelle",
              filter: "any_cost_center"},
    "budget" => {label: "Budget", note: "nach Budget-Zuordnung", filter: "budget_cost_center"}
  }.freeze

  def fin_cost_center_view_options = COST_CENTER_VIEWS.map { |view, info| [view, info[:label]] }

  def fin_cost_center_view_note(view) = COST_CENTER_VIEWS.fetch(view)[:note]

  def fin_cost_center_bookings_path(number, view)
    bookings_filter_path([[[COST_CENTER_VIEWS.fetch(view)[:filter], "in", number]]])
  end

  # The Buchhaltung of the group a unit's own cost center belongs to (the group
  # whose cost_center_numbers name it), nil for any other cost center and for
  # one no group carries. The tables declare it as a double link beside
  # "Detailseite", the cost center's page puts it into its header.
  def fin_unit_group_bookkeeping_path(cost_center)
    return nil unless cost_center&.is_unit_cost_center

    group = fin_groups_by_cost_center_number[cost_center.number]
    group && group_finance_bookkeeping_path(group)
  end

  # The same as a double-link declaration (`t.detail_link`,
  # shared/wsjrdp/_detail_links): its url lambda takes a WsjrdpCostCenter or a
  # row that carries one (#cost_center).
  def fin_unit_group_bookkeeping_link
    {label: "Gruppen-Buchhaltung", icon: :book, title: "Buchhaltung der Gruppe öffnen",
     title_new_tab: "Buchhaltung der Gruppe in neuem Tab öffnen",
     url: ->(row) { fin_unit_group_bookkeeping_path(row.respond_to?(:cost_center) ? row.cost_center : row) }}
  end

  # {cost-center number => group}, ONE query per response for every row of a
  # table; a number two groups carry goes to the first by name.
  def fin_groups_by_cost_center_number
    # rubocop:disable Rails/HelperInstanceVariable -- per-response memo
    @fin_groups_by_cost_center_number ||= Group
      .where("groups.additional_info -> 'cost_center_numbers' IS NOT NULL")
      .where(deleted_at: nil).order(:name)
      .each_with_object({}) do |group, map|
        Array(group.cost_center_numbers).each { |number| map[number] ||= group }
      end
    # rubocop:enable Rails/HelperInstanceVariable
  end

  # The two choices of the flag's select on the detail. It is a plain yes/no,
  # so there is no third "nicht gesetzt": NULL and false mean the same thing.
  def fin_unit_cost_center_options = [["ja", "true"], ["nein", "false"]]

  # The total the pages show, generated by the database: the yearly sum or the
  # explicit total, whichever is larger in absolute value.
  def fin_format_wsjrdp_cost_center_effective_total_budget(cost_center)
    fin_money(cost_center.effective_total_budget)
  end
end
