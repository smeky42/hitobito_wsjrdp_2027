# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Block-based builder for the shared expandable table widget
# (shared/wsjrdp/_expandable_table). Collects settings via named methods and
# produces the locals hash the partial expects, so callers don't have to
# assemble ~25 keyword arguments by hand.
#
#   = wsjrdp_expandable_table do |t|
#     t.rows    transactions, id: "mtx"     # a Wsjrdp::ExpandableTableRows of the host
#     t.columns moss_transaction_table_columns(transactions.state), menu: true
#     t.row_key { |tx| tx.id }
#     t.detail_page { |tx| moss_transaction_path(tx) }
#     t.detail  { |tx, ctx| render ... }
#     t.sort    multi: true
#     t.paging                                    # or per_options: [10, 25, :all]
#     t.filter  filter_cfg
#     t.summary "42 Transaktionen"
#   end
#
# A table is named ONCE, by `t.rows`: the host's Wsjrdp::ExpandableTableRows
# carries both halves the widget needs -- the resolved Wsjrdp::TableState (the
# param namespace, the sort, the visible columns, the page size, the page, the
# open rows, the filter and the nesting level, all with their defaults from the
# controller's policy) and the current page of rows. `t.state` / `t.data` stay
# for the rare table that has no rows object.
# See doc/plans/2026-09_expandable-table-state.md.
#
class Wsjrdp::ExpandableTableBuilder
  # The page-size steps of `t.paging` when a host names none. `:all` is the
  # symbol the state resolves to (wire form "all", labelled "Alle").
  DEFAULT_PER_OPTIONS = [25, 50, 100, 200, 500, :all].freeze

  def initialize
    @locals = {}
  end

  # THE table: a Wsjrdp::ExpandableTableRows, which brings its own state and its
  # own current page. Equivalent to `t.state rows.state, id: id` + `t.data
  # rows.page`, so a view names its table exactly once. `id:` overrides the DOM
  # id prefix (default: the state's prefix).
  def rows(value, id: nil)
    state(value.state, id: id)
    data(value.page)
  end

  # The resolved Wsjrdp::TableState of this table (required unless `t.rows` set
  # it). Two tables on one page use states with different prefixes, so they
  # page/sort/filter independently. `id:` overrides the DOM id prefix (default:
  # the prefix).
  def state(value, id: nil)
    @locals[:state] = value
    @locals[:id_prefix] = id || value.prefix.presence
  end

  # The row collection and (optionally separate) pagination object.
  # When pagination is the same object as rows (the common case), pass only rows.
  def data(rows, pagination: rows)
    @locals[:rows] = rows
    @locals[:pagination] = pagination
  end

  # Column definitions. +cols+ is the FULL set of column hashes the partial
  # expects; which of them are visible, and in which order, comes from the state.
  #   menu:  show the column hamburger (default false)
  #   extra: host-injected columns outside the picker (e.g. a proposal column)
  def columns(cols, menu: false, extra: nil)
    @locals[:columns] = cols
    @locals[:columns_menu] = menu
    @locals[:extra_columns] = extra if extra
  end

  # Gaps that grow with a table that has room to spare -- AFTER the columns
  # with `grow:` have widened by `grow_max` per unit of their weight: every pair of
  # neighbouring shown columns gets one -- except two columns of one group and
  # the pairs in `except:` ([["planned", "activated_at"]]) --, and all of them
  # grow alike, together with the columns that declare `grow:`, until a gap
  # reaches `max:` (DEFAULT_GAP_MAX unless given). Then the table stops
  # widening, and the filter and the toolbar above it -- the column menu at its
  # right -- stop at the same width. At the table's
  # minimum width every gap is 0. See doc/wsjrdp/expandable_table.md.
  def gaps(max: DEFAULT_GAP_MAX, grow_max: DEFAULT_GROW_MAX, except: [])
    @locals[:gaps] = {max: max.to_s, grow_max: grow_max.to_s, except: Array(except).map { |pair| pair.map(&:to_s) }}
  end

  # How far a gap grows unless the table says otherwise: room enough to let a
  # table breathe on a wide screen, not so much that its columns drift apart.
  DEFAULT_GAP_MAX = "4rem"
  # How far a growing column widens per unit of its `grow:` weight before the
  # gaps get any room.
  DEFAULT_GROW_MAX = "2rem"

  # Unique key per row (for DOM ids, open-state and selection).
  def row_key(&block)
    @locals[:row_key] = block
  end

  # The PRIMARY double link of the detail's header line: "Detailseite", the
  # row's own page. The block returns the path; a blank one renders no link for
  # that row. Declaring it (or a #detail_link) makes the table expandable even
  # without a detail -- the detail row then holds the header line alone.
  # narrow_only: true shows it only while the table is narrower than its
  # narrowest width (where its columns with `narrow: false` collapse) -- for
  # a table whose page link is a column of its own otherwise.
  # column: true adds that column itself: last, always, a compact double
  # button (keeping the row's height) that gives way where the table
  # would scroll (`narrow: false`) -- the detail's link shows then instead
  # (narrow_only).
  # links: how that column shows until the columns menu says otherwise --
  # "auto" (the default), "always" or "never".
  # float: the detail's header line stands at the right of the detail's
  # content, which flows past it, rather than taking a line of its own --
  # true by default with `column:`; false keeps the line.
  def detail_page(narrow_only: false, column: false, links: "auto", float: column, &block)
    unless %w[auto always never].include?(links.to_s)
      raise ArgumentError, "detail_page links: #{links.inspect} is not one of auto, always, never"
    end

    @locals[:detail_page] = block
    @locals[:detail_page_narrow_only] = narrow_only || column
    @locals[:detail_page_column] = column
    @locals[:detail_page_links] = links.to_s
    @locals[:detail_links_float] = float
  end

  # The header line of a LAZY detail (detail_src) as a narrow column at the
  # right, the loaded detail beside it as a block of its own: narrower, so it
  # never runs under the buttons and its field list stays aligned. The
  # detail kit's inline-edit toggle ("Bearbeiten", doc/fin/detail_partials.md)
  # joins the column; on a phone the buttons are one line above the detail.
  def detail_links_aside
    @locals[:detail_links_aside] = true
  end

  # An ADDITIONAL double link in the detail's header line, left of the primary
  # one and in declaration order (callable several times). The block returns the
  # URL, or nil for a row that has no such target (no group is rendered then).
  #   label:          the left part's text
  #   icon:           its FontAwesome 5 name WITHOUT the "fa-" prefix
  #   title:          tooltip/aria-label of the left (same tab) part
  #   title_new_tab:  tooltip/aria-label of the right (new tab) part
  def detail_link(label:, icon:, title:, title_new_tab:, &block)
    (@locals[:detail_links] ||= []) <<
      {label: label, icon: icon, title: title, title_new_tab: title_new_tab, url: block}
  end

  # Server-rendered inline detail. The block receives (row) or (row, table_context).
  def detail(&block)
    @locals[:detail] = block
  end

  # Lazy-loaded detail via turbo frame. The block returns a URL.
  def detail_src(&block)
    @locals[:detail_src] = block
  end

  # Content of the page that belongs to the table but stands above its filter
  # line (an inbox, a hint): rendered first, and as wide as the table at most
  # -- the same max-width the filter line and the table get with `t.gaps`.
  #   t.above render("things/inbox")
  def above(html)
    @locals[:above] = html
  end

  # Content injected at the top of each detail.
  def detail_top(&block)
    @locals[:detail_top] = block
  end

  # Content injected at the bottom of each detail.
  def detail_extra(&block)
    @locals[:detail_extra] = block
  end

  # Sort DISPLAY mode. The sort itself -- and its default -- lives in the state.
  #   multi: multi-column sort (default true); false keeps at most one key
  def sort(multi: true)
    @locals[:multi_sort] = multi
  end

  # Turns paging on: page links above and below the table, and the "pro Seite"
  # select (unless the controller fixed the page size). The current page and page
  # size come from the state, their defaults from the policy -- a bare `t.paging`
  # is therefore the normal call.
  #   per_options: the select's choices, `:all` being "Alle" (default: the list
  #                below; pass one only when this table wants other steps)
  def paging(per_options: DEFAULT_PER_OPTIONS)
    @locals[:per_options] = per_options
  end

  # CNF filter configuration: the DISPLAY options of the builder (`apply_url:`,
  # `condensed_locked:`, `disabled:`) plus `presets:` -- this table's
  # quick-select filter presets when the VIEW declares them rather than the
  # controller's policy. Takes a Hash (what the bookings adapter passes through)
  # or keywords:
  #
  #   t.filter apply_url: apply_personal_accounts_path,
  #     presets: [{key: "with_bookings", label: "Nur mit Buchungen",
  #                slots: [[["booking_count", "gt", 0]]]}]
  #
  # A preset may also carry icon: (a FontAwesome 5 name WITHOUT the "fa-"
  # prefix) and css_class: (added verbatim to its toggle link); both are display
  # only and default to nil.
  #
  # Declaring presets HERE and in the policy is a host error and raises in
  # #to_locals -- there is one place per table, never two.
  #
  # `panel: false` renders the Schnellauswahl alone: no filter pane and no
  # toggle to open one, the applied filter's chips as plain text. Such a table
  # needs no apply_url -- every toggle is a GET.
  def filter(config = nil, **options)
    @locals[:filter] = options.any? ? (config || {}).merge(options) : config
  end

  # Summary line shown above the table (e.g. "42 Buchungen · Summe: 1.234 €").
  def summary(text)
    @locals[:summary] = text
  end

  # The view switch of the toolbar: `label` in front of a segmented control
  # with one segment per [value, text] of `options`, each a link that sets the
  # table's view (the policy's `view: {values:}`; a value it does not declare
  # raises). The host reads the chosen view from the state.
  #   t.view label: "Summen nach", options: [["primary", "Primär"], ["budget", "Budget"]]
  def view(label:, options:)
    @locals[:view] = {label: label, options: options}
  end

  # A footer row under the rows (a sum row): the block returns one visible
  # column's cell, given that column's config ->(col){ html }; nil leaves the
  # cell empty.
  def footer(&block)
    @locals[:footer] = block
  end

  # Row selection configuration hash (name, id_field, form, …).
  def selection(config)
    @locals[:selection] = config
  end

  # The bar of bulk actions over the selected rows (Wsjrdp::BulkActions,
  # shared/wsjrdp/_expandable_table_bulk_bar): always there, its actions
  # disabled without a selection, so the table never moves; its box of
  # actions and the table's header row stay at the top while the page
  # scrolls; it says
  # how many rows are selected (and their sum with `sum: true`, from the rows'
  # `amount`), offers the first `inline` actions as buttons and the others
  # under "Weitere", and posts the chosen action with the selection to `url`.
  # Every action opens a panel -- its select, its hint, with `preview_url` the
  # rows it will touch (Wsjrdp::BulkActionable#render_bulk_preview) -- whose
  # button runs it. It is the form the selection's checkboxes name
  # (selection[:form]).
  # `totals`: {"all" => [count, sum_cents], "<atom>" => [count, sum_cents]} for
  # an all-pages selection; `frame`: the turbo frame the answer goes to. Needs
  # #selection; a host that hands the selection in a Hash may put these under
  # its :bulk_actions key instead.
  #
  # `quickselect`: {"<atom>" => label, ...}, the quick-select over all pages
  # below the actions (counts from `totals`). With the bar the table's top
  # paging stands below it, right above the table.
  def bulk_actions(actions, url:, preview_url: nil, inline: 3, totals: {}, sum: false, frame: "_top",
    quickselect: nil, before_toolbar: false)
    @locals[:bulk_actions] = {actions: actions, url: url, preview_url: preview_url, inline: inline,
                              totals: totals, sum: sum, frame: frame, quickselect: quickselect,
                              before_toolbar: before_toolbar}
  end

  # Compact in-detail rendering mode.
  def condensed(value = true)
    @locals[:condensed] = value
  end

  # Per-row CSS class lambda.
  def row_class(&block)
    @locals[:row_class] = block
  end

  # Which rows of an expandable table open a detail: ->(row){ true/false }. A
  # row the block answers false for is a plain row -- no disclosure, no detail
  # row (e.g. a sum row sorted among the others). Without the block every row
  # does.
  def detail_if(&block)
    @locals[:detail_if] = block
  end

  # --- sub-rows: a row that brings rows of its own ---------------------------
  #
  # The block returns the sub-rows of one row (nil or an empty list: none).
  # They are rendered right after the row, inside the same
  # <tbody class="exp-group">, with the table's VISIBLE columns -- so a column
  # hidden through the menu is hidden in every row of the group. Sorting,
  # paging, the filter, the selection, the open-rows param and the summary
  # count the PARENT rows only; nothing about a sub-row reaches
  # Wsjrdp::ExpandableTableRows or the state.
  def sub_rows(&block)
    @locals[:sub_rows] = block
  end

  # The HTML of ONE sub-row cell. The block gets the sub-row and the column
  # description the head cells get (a Hash with :key, :numeric, :css_class, …),
  # so the same sub-row renders differently per column; for a merged run (a
  # column's `merge:`) the run's first column, with :merged_keys -- the keys of
  # the run's shown columns. Required as soon as #sub_rows is declared.
  def sub_cell(&block)
    @locals[:sub_cell] = block
  end

  # Per-sub-row CSS class lambda (the sub-row's own <tr>).
  def sub_row_class(&block)
    @locals[:sub_row_class] = block
  end

  # Per-group CSS class lambda: the class of the <tbody class="exp-group"> that
  # holds a row, its sub-rows and its detail row. The block gets the PARENT row.
  def group_class(&block)
    @locals[:group_class] = block
  end

  # The assembled locals hash for the partial.
  def to_locals
    validate_filter_presets!
    validate_sub_rows!
    validate_bulk_actions!
    @locals
  end

  private

  # A table's filter presets are declared in ONE place: the controller's policy
  # (`filter: {..., presets: [...]}`) or the view (`t.filter presets: [...]`).
  # Both at once is ambiguous -- which list is "the" Schnellauswahl? -- so it
  # fails loudly here, where the two sources meet.
  def validate_filter_presets!
    view_presets = @locals[:filter].is_a?(Hash) ? @locals[:filter][:presets] : nil
    state = @locals[:state]
    return if view_presets.blank? || state.nil? || state.filter.presets.empty?

    raise ArgumentError, "table #{state.store_key.inspect} (prefix #{state.prefix.inspect}) " \
                         "declares filter presets in its policy AND in the view -- declare them once"
  end

  # The bulk-action bar acts on the selected rows, so it needs a selection --
  # and its form is the one the selection's checkboxes name.
  def validate_bulk_actions!
    return if @locals[:bulk_actions].nil?

    form = @locals[:selection].is_a?(Hash) && @locals[:selection][:form]
    raise ArgumentError, "expandable_table declares bulk_actions but no selection with a form" if form.blank?
  end

  # Sub-rows are rendered cell by cell, so the two halves belong together: the
  # widget could not put a sub-row into the table's columns without #sub_cell.
  # It fails here rather than at the first row that brings one.
  def validate_sub_rows!
    return if @locals[:sub_rows].nil? || @locals[:sub_cell]

    raise ArgumentError, "expandable_table declares sub_rows but no sub_cell -- " \
                         "a sub-row's cells are rendered by sub_cell(sub, col)"
  end
end
