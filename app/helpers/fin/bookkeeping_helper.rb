# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Cell rendering and inline-detail rendering for the Buchhaltung summary tables
# (Sachkonten, Kostenstellen, Kreditoren). What a column IS -- label, width,
# wire token, sort extractor, shown by default -- lives in
# Fin::BookkeepingSummaryColumns; this module only adds the cells, which need
# the lookup maps (account_kinds, ledger_account_records, ...) of the
# Buchhaltung resource controllers (Fin::LedgerAccountsController,
# Fin::CostCentersController, Fin::PersonalAccountsController).
module Fin::BookkeepingHelper
  def bookkeeping_muted_dash
    content_tag(:span, "—", class: "text-muted")
  end

  # The Summe / Saldo cell of the three summaries, in the money format of the
  # Finanzen lists (Fin::MoneyHelper): the number and the currency's symbol.
  def bookkeeping_sum_cell(value) = fin_money(value)

  # The detail view of an item (currently the Sachkonten): a list of metadata
  # fields plus the item's embedded, paged bookings table (a
  # Wsjrdp::ExpandableTableRows, see fin/bookings/_embedded). Rendered the same
  # way inline (lazy-loaded detail row) and on the dedicated page. Kreditoren and
  # Kostenstellen build their detail through the shared kit instead
  # (fin/personal_accounts/_detail, fin/cost_centers/_detail,
  # Fin::DetailHelper).
  def bookkeeping_item_detail(fields:, item_bookings:, show_all_path:, all_label:)
    render "fin/shared/item_detail", fields: fields, item_bookings: item_bookings,
      show_all_path: show_all_path, all_label: all_label
  end

  def account_item_detail(number)
    bookkeeping_item_detail(fields: account_detail_fields(number),
      item_bookings: account_bookings(number),
      # The embedded list shows the account's legs on EITHER side
      # (DatevBooking.legs), so the link asks for "Konto oder Gegenkonto".
      show_all_path: bookings_filter_path([[["any_account", "in", number]]]),
      all_label: "In Buchungen-Ansicht öffnen")
  end

  # "In Buchungen-Ansicht öffnen": the Buchungen listing (fin/bookings) pinned
  # to this item. The Buchungen page reads its filter from the ?f= param alone
  # (Rison, short keys -- doc/wsjrdp/generic_filter_builder.md §2.8), so the
  # link carries a long-form CNF tree encoded through the bookings page's OWN
  # schema and its own param name; a renamed attribute or field letter can
  # therefore not leave a stale link here. Encoding against the schema REDUCED
  # by the bookings page's exclude list is the same schema that page decodes
  # with, so nothing is encoded that would be dropped on arrival. `tree` is
  # long-form ([[[attribute, operator, *operands]]]); slots are ANDed,
  # conditions inside a slot ORed. Encoding is tolerant and yields nil when
  # nothing survives -- then the link goes to the unfiltered listing.
  def bookings_filter_path(tree)
    schema = Fin::DatevBookingsFilterSchema.bound(
      except: Fin::BookingsController::EXCLUDED_FILTER_ATTRIBUTES
    )
    rison = Fin::DatevBookingsFilterSchema.encode_tree(tree, schema: schema)
    return bookings_path if rison.blank?

    param = Fin::BookingsController::BOOKINGS_POLICY.param_name(:filter)
    "#{bookings_path}?#{param}=#{Wsjrdp::Filtering::UrlCodec.escape_for_query(rison)}"
  end

  # [label, value] metadata pairs (blank values are dropped in the partial).
  def account_detail_fields(number)
    a = ledger_account_records[number]
    [["Bezeichnung", a&.name], ["Kurzname", a&.short_name],
      ["Kontoart", account_kind_label(a&.account_kind)]]
  end

  # Metadata of a Buchungsstapel (DATEV booking batch). [label, value] pairs;
  # blank values are dropped by shared/_detail_fields.
  def booking_batch_detail_fields(batch)
    period = [batch.period_from, batch.period_to].map { |d| fin_date(d) }
      .compact.join(" – ")
    [
      ["Bezeichnung", batch.label],
      ["Zeitraum", period],
      ["Berater", batch.consultant_number],
      ["Mandant", batch.client_number],
      ["Wirtschaftsjahr-Beginn", fin_date(batch.financial_year_start)],
      ["Sachkontenlänge", batch.ledger_account_number_length],
      ["Kontenrahmen", batch.datev_chart_of_accounts_number],
      ["Währung", batch.base_currency],
      ["Buchungstyp", batch.booking_type],
      ["Herkunft (HK)", batch.origin_indicator],
      ["Primanota-Nr.", batch.primanota_number],
      ["Festschreibung", (batch.is_finalized ? "ja" : "nein")],
      ["DATEV-Erstellung", fin_date_time(batch.datev_created_at)],
      ["Quelldatei", batch.source_file]
    ]
  end

  # The three summary tables as shared/_expandable_table column configs: the
  # descriptions of Fin::BookkeepingSummaryColumns plus this page's cells.
  #
  # The Sachkonten table is RELATION-backed
  # (WsjrdpLedgerAccount.with_booking_summary), so its cells receive a
  # WsjrdpLedgerAccount carrying the two aggregate columns, and nothing needs a
  # per-page name lookup.
  def sachkonten_columns
    summary_columns(Fin::BookkeepingSummaryColumns::LEDGER_ACCOUNTS,
      "number" => ->(a) { a.number },
      "name" => ->(a) { a.name.presence || bookkeeping_muted_dash },
      "short_name" => ->(a) { a.short_name.presence || bookkeeping_muted_dash },
      "account_kind" => ->(a) { account_kind_label(a.account_kind).presence || bookkeeping_muted_dash },
      "status" => ->(a) { fin_number_status_cell(a.status) },
      "owner_moss_status" => ->(a) { fin_owner_moss_status_cell(a.owner_moss_status) },
      "is_unit_budget" => ->(a) { account_unit_budget_label(a.is_unit_budget) },
      "booking_sum" => ->(a) { bookkeeping_sum_cell(a.booking_sum) },
      "booking_count" => ->(a) { a.booking_count })
  end

  # The Kostenstellen table is RELATION-backed
  # (WsjrdpCostCenter.with_booking_summary), so its cells receive a
  # WsjrdpCostCenter carrying the two aggregate columns, not a row Hash.
  def kostenstellen_columns
    summary_columns(Fin::BookkeepingSummaryColumns::COST_CENTERS,
      "number" => ->(c) { c.number },
      "name" => ->(c) { c.name.presence || bookkeeping_muted_dash },
      "short_name" => ->(c) { c.short_name.presence || bookkeeping_muted_dash },
      "status" => ->(c) { fin_number_status_cell(c.status) },
      "owner_moss_status" => ->(c) { fin_owner_moss_status_cell(c.owner_moss_status) },
      "is_unit_cost_center" => ->(c) { fin_unit_cost_center_label(c.is_unit_cost_center) },
      "booking_sum" => ->(c) { bookkeeping_sum_cell(c.booking_sum) },
      "booking_count" => ->(c) { c.booking_count })
  end

  # The Kreditoren table is relation-backed as well, so its cells receive a
  # WsjrdpPersonalAccount (with the two aggregate columns of
  # .with_booking_summary) and nothing needs a per-page name lookup.
  def kreditoren_columns
    summary_columns(Fin::BookkeepingSummaryColumns::PERSONAL_ACCOUNTS,
      "number" => ->(a) { a.number },
      "name" => ->(a) { a.name.presence || bookkeeping_muted_dash },
      "status" => ->(a) { fin_number_status_cell(a.status) },
      "owner_moss_status" => ->(a) { fin_owner_moss_status_cell(a.owner_moss_status) },
      "is_unit_budget" => ->(a) { account_unit_budget_label(a.is_unit_budget) },
      "booking_balance" => ->(a) { bookkeeping_sum_cell(a.booking_balance) },
      "booking_count" => ->(a) { a.booking_count })
  end

  def buchungsstapel_columns
    summary_columns(Fin::BookingBatchesColumns::BATCHES,
      "label" => ->(b) { b.label },
      "period" => ->(b) { b.period_to&.strftime("%Y-%m") || bookkeeping_muted_dash },
      "primanota_number" => ->(b) { b.primanota_number.presence || bookkeeping_muted_dash },
      "period_from" => ->(b) { fin_date(b.period_from) || bookkeeping_muted_dash },
      "period_to" => ->(b) { fin_date(b.period_to) || bookkeeping_muted_dash },
      "booking_count" => ->(b) { b.booking_count },
      "is_finalized" => ->(b) { b.is_finalized ? "ja" : "nein" })
  end

  # The status of a number: its icon, tinted, the word as tooltip and for
  # screen readers (shared/wsjrdp/_number_status_styles).
  def fin_number_status_cell(status)
    label = Fin::NumberStatuses.label(status)
    content_tag(:span, class: "number-status #{Fin::NumberStatuses.css_class(status)}", title: label) do
      safe_join([content_tag(:i, "", class: Fin::NumberStatuses.icon(status), "aria-hidden": "true"),
        content_tag(:span, label, class: "visually-hidden")])
    end
  end

  def fin_owner_moss_status_cell(status)
    status.present? ? fin_moss_status_label(status) : bookkeeping_muted_dash
  end

  # DELETED orange, as Moss shows deleted records.
  def fin_moss_status_label(status)
    label = Fin::MossOrganisationFilter.status_label(status)
    (status == Wsjrdp::Sync::NumberLinks::DELETED) ? content_tag(:span, label, class: "moss-status-deleted") : label
  end

  # The status and the Moss owner on the detail of a number.
  %w[wsjrdp_cost_center wsjrdp_ledger_account wsjrdp_personal_account].each do |model|
    define_method(:"fin_format_#{model}_status") do |record|
      safe_join([fin_number_status_cell(record.status), Fin::NumberStatuses.label(record.status)], " ")
    end
    define_method(:"fin_format_#{model}_moss_owner") { |record| record.owner&.to_s }
    define_method(:"fin_format_#{model}_moss_owner_status") { |record| fin_moss_owner_status(record.owner) }
  end

  def fin_moss_owner_status(owner)
    return if owner.nil?
    return {value: fin_moss_status_label(owner.moss_status), help: "nicht mehr in Moss"} if owner.removed_from_moss?

    fin_moss_status_label(owner.moss_status)
  end

  # The choices of a number's status on its edit page.
  def fin_number_status_options(record) = fin_number_statuses(record).map { |status| [Fin::NumberStatuses.label(status), status] }

  def fin_number_status_editable?(record) = can?(:update, record) && fin_number_statuses(record).many?

  def fin_number_statuses(record) = Fin::NumberStatuses.choosable(record.status, manage: can?(:admin_finance, record))

  def fin_number_status_help = "Nur „Aktiv“ steht in Auswahllisten. Ein Abgleich mit Moss setzt den Status neu, " \
    "wenn sich der Moss-Status des Besitzers ändert; eine gebuchte Nummer bleibt dabei aktiv. " \
    "Löschen und Wiederherstellen nur mit Verwaltungsrecht."

  # --- Unit-Budget on an ACCOUNT ---------------------------------------------

  # The account's own flag in words. NOT NULL with `true` as its default, so
  # there is no third state to render here -- the three-step rule that turns two
  # accounts into a booking's answer lives on DatevBooking.
  def account_unit_budget_label(flag) = flag ? "ja" : "nein"

  # The two choices of the account edit pages' select, shared by the Sachkonten
  # and the Kreditoren detail.
  def fin_account_unit_budget_options = [["ja", "true"], ["nein", "false"]]

  def fin_account_description_help = "Für alle sichtbar, die dieses Konto sehen."

  def fin_account_comment_help = "Nur sichtbar für Personen mit Finanz-Schreibrechten."

  # The aliases of a Sachkonto or Kreditor, each with the other accounts it
  # names as well.
  def fin_account_aliases_value(account)
    return nil if account.aliases.blank?

    clashes = Fin::AccountNames.clashes(account)
    return account.aliases.join(", ") if clashes.empty?

    safe_join([account.aliases.join(", "), fin_account_alias_clashes(clashes)])
  end

  # Chips, one per alias, warned about while typed when another account goes
  # by the same name.
  def fin_account_aliases_input(f, _row)
    id = "#{f.object_name}_aliases"
    safe_join([
      render("shared/wsjrdp/tag_select_js"),
      render("fin/shared/account_aliases_js"),
      wsjrdp_tag_select("#{f.object_name}[aliases][]", [], f.object.aliases, create: "\\S", id: id,
        placeholder: "Alias eingeben, mit Enter übernehmen"),
      content_tag(:script, Fin::AccountNames.index(except: f.object).to_json.html_safe,
        type: "application/json", id: "#{id}_names"),
      content_tag(:div, "", data: {fin_alias_clashes: id})
    ])
  end

  def fin_account_alias_clashes(clashes)
    content_tag(:div, class: "alert alert-warning py-1 px-2 mt-1 mb-0 small") do
      safe_join(clashes.map { |text, places| content_tag(:div, "„#{text}“ heißt auch: #{places.join(", ")}") })
    end
  end

  # Pairs each described column with its cell. `cells` is keyed by column key and
  # is fetched, so a column without a cell (or a cell without a column) raises
  # here instead of rendering an empty table cell.
  def summary_columns(columns, cells)
    columns.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end
end
