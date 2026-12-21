# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The Abstimmung page "Kreditoren ↔ Personen" at
# /fin/reconciliation/personal_account_people: links a personal account named
# "TN <id>" to the person it names, rejects that person, or unlinks a linked
# account.
class Fin::PersonalAccountPeopleController < Fin::FinController
  include Wsjrdp::TableStateful
  include Wsjrdp::BulkActionable

  before_action :authorize_show
  before_action :authorize_update, only: %i[bulk bulk_linked restore]

  helper_method :person_links, :deviating_rows, :open_rows, :linked_rows, :link_authors, :preselected_ids

  DEVIATING_POLICY = wsjrdp_expandable_table_policy prefix: "pd",
    columns: Fin::PersonalAccountPeopleColumns::COLUMNS,
    cols: {default: %w[account name bank person status moss datev]},
    sort: {default: [["account", "desc"]]},
    per_page: {default: 50}

  OPEN_POLICY = wsjrdp_expandable_table_policy prefix: "po",
    columns: Fin::PersonalAccountPeopleColumns::COLUMNS,
    cols: {default: Fin::PersonalAccountPeopleColumns::COLUMNS.default_keys},
    sort: {default: [["match", "asc"], ["account", "desc"]]},
    per_page: {default: 50}

  LINKED_POLICY = wsjrdp_expandable_table_policy prefix: "pl",
    columns: Fin::PersonalAccountPeopleColumns::COLUMNS,
    cols: {default: %w[match account name iban person status linked moss datev]},
    sort: {default: [["account", "desc"]]},
    per_page: {default: 50}

  OPEN_ACTIONS = Wsjrdp::BulkActions.define(noun: {one: "Kreditor", many: "Kreditoren"}) do |a|
    a.action key: "link", label: "Verknüpfen", icon: :link,
      hint: {one: "Verknüpft 1 Kreditor mit der Person seines Namens",
             many: "Verknüpft %{count} Kreditoren mit den Personen ihrer Namen"},
      done: "%{count} Kreditoren verknüpft.",
      authorize: [:update, WsjrdpPersonalAccount], apply: :bulk_link
    a.action key: "dismiss", label: "Ablehnen", icon: :ban,
      hint: {one: "Lehnt die Person für 1 Kreditor ab", many: "Lehnt die Personen für %{count} Kreditoren ab"},
      done: "%{count} Vorschläge abgelehnt.",
      authorize: [:update, WsjrdpPersonalAccount], apply: :bulk_dismiss
  end

  LINKED_ACTIONS = Wsjrdp::BulkActions.define(noun: {one: "Verknüpfung", many: "Verknüpfungen"}) do |a|
    a.action key: "unlink", label: "Verknüpfung lösen", icon: :unlink,
      hint: {one: "Löst 1 Verknüpfung", many: "Löst %{count} Verknüpfungen"},
      done: "%{count} Verknüpfungen gelöst.",
      authorize: [:update, WsjrdpPersonalAccount], apply: :bulk_unlink, danger: true
  end

  def index
  end

  def bulk
    redirect_to reconciliation_personal_account_people_path,
      **run_bulk_action(OPEN_ACTIONS, scope: WsjrdpPersonalAccount.where(id: open_person_links.map { |row| row.account.id }))
  end

  def bulk_linked
    redirect_to reconciliation_personal_account_people_path,
      **run_bulk_action(LINKED_ACTIONS, id_param: :linked_ids,
        scope: WsjrdpPersonalAccount.where(id: person_links.linked.map { |row| row.account.id }))
  end

  def restore
    row = person_links.find(params[:number])
    row&.account&.undeny_represented_person!(row.person.id)
    redirect_to reconciliation_personal_account_people_path, notice: "Vorschlag wiederhergestellt."
  end

  private

  def deviating_rows
    @deviating_rows ||= Wsjrdp::ExpandableTableRows.new(wsjrdp_expandable_table_state(DEVIATING_POLICY),
      person_links.deviating, sort: Fin::PersonalAccountPeopleColumns.sort_lambdas,
      tiebreaker: ->(row) { row.account.number })
  end

  def linked_rows
    @linked_rows ||= Wsjrdp::ExpandableTableRows.new(wsjrdp_expandable_table_state(LINKED_POLICY), person_links.linked,
      sort: Fin::PersonalAccountPeopleColumns.sort_lambdas, tiebreaker: ->(row) { row.account.number })
  end

  # Who linked each account, by the author in its link provenance.
  def link_authors
    @link_authors ||= Person.where(id: person_links.linked.map { |row| row.account.represented_person_link_meta["author_id"] })
      .index_by(&:id)
  end

  def person_links
    @person_links ||= Fin::PersonalAccountPersonLinks.new
  end

  def open_person_links = person_links.matching + person_links.not_matching

  # Suggestions whose IBAN matches and whose bank details equal the refund
  # account's start selected, unless the account is deleted in Moss.
  def preselected_ids
    person_links.matching.select { |row| row.bank_deviations.empty? && row.account.usable_supplier? }.map { |row| row.account.id }
  end

  def open_rows
    @open_rows ||= Wsjrdp::ExpandableTableRows.new(wsjrdp_expandable_table_state(OPEN_POLICY), open_person_links,
      sort: Fin::PersonalAccountPeopleColumns.sort_lambdas, tiebreaker: ->(row) { row.account.number })
  end

  # Links only while the personal account stands for no person; one linked
  # meanwhile is not counted.
  def bulk_link(ids, _value)
    selected(ids).count do |row|
      classification = row.iban_match? ? "name_iban" : "name"
      meta = Fin::LinkMeta.manual(author_id: current_person.id).merge("classification_string" => classification)
      row.account.link_represented_person!(row.person.id, meta)
    end
  end

  def bulk_dismiss(ids, _value)
    dismissed = selected(ids)
    dismissed.each { |row| row.account.deny_represented_person!(row.person.id) }
    dismissed.size
  end

  # Unlinks the person each selected account stands for now.
  def bulk_unlink(ids, _value)
    WsjrdpPersonalAccount.where(id: ids).to_a.count do |account|
      account.unlink_represented_person!(account.represented_person_id)
    end
  end

  def selected(ids) = open_person_links.select { |row| ids.include?(row.account.id) }

  def authorize_show = authorize!(:show, WsjrdpPersonalAccount)

  def authorize_update = authorize!(:update, WsjrdpPersonalAccount)
end
