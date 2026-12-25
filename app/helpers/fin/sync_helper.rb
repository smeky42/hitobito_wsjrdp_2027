# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The pages of the Synchronisation.
module Fin::SyncHelper
  STATE_CLASSES = {
    "starting" => "text-bg-info", "deleting" => "text-bg-dark", "planned" => "text-bg-primary",
    "applying" => "text-bg-info", "stopped" => "text-bg-warning",
    "applied" => "text-bg-success", "partly_applied" => "text-bg-warning", "failed" => "text-bg-danger",
    "cancelled" => "text-bg-secondary", "stale" => "text-bg-warning", "skipped" => "text-bg-secondary",
    "unchanged" => "text-bg-light border"
  }.freeze

  STATE_ICONS = {
    "starting" => "fa-hourglass-start", "deleting" => "fa-trash", "planned" => "fa-clipboard-list",
    "applying" => "fa-hourglass-half", "stopped" => "fa-pause-circle", "applied" => "fa-check",
    "partly_applied" => "fa-tasks", "failed" => "fa-times", "cancelled" => "fa-ban", "stale" => "fa-redo",
    "skipped" => "fa-forward", "unchanged" => "fa-minus"
  }.freeze

  # The look of a notice per level: warning yellow, important blue, hint grey.
  NOTICE_ALERTS = {"warning" => "alert-warning", "important" => "alert-info", "hint" => "alert-secondary"}.freeze
  NOTICE_BADGES = {"warning" => "text-bg-warning", "important" => "text-bg-info", "hint" => "text-bg-secondary"}.freeze

  LIFECYCLE_CLASSES = {"temporary" => "text-bg-light border", "dry_run" => "text-bg-secondary",
                       "permanent" => "text-bg-success"}.freeze

  # The page of a source, where its runs are listed.
  def fin_sync_source_path(source)
    case source.to_s
    when Wsjrdp::Sync::MossApi::KIND then fin_sync_moss_api_path
    when Wsjrdp::Sync::MossCsv::KIND then fin_sync_moss_csv_path
    else fin_sync_path
    end
  end

  # The file a part of a CSV run read, nil for any other part.
  def fin_sync_part_document(part)
    kind = fin_sync_part_class(part).try(:csv_kind)
    kind && part.run.documents.find { |document| document.secondary_key == kind.to_s }
  end

  # The part that read a file of the run.
  def fin_sync_document_part(run, document)
    run.parts.find { |part| fin_sync_part_class(part).try(:csv_kind).to_s == document.secondary_key }
  end

  def fin_sync_key_id(key) = Wsjrdp::Sync::Plan.key_id(key)

  # "52,2 KB"
  def fin_sync_size(bytes) = number_to_human_size(bytes, separator: ",", delimiter: ".")

  def fin_sync_kind_label(kind) = t("fin.sync.moss_csv.kinds.#{kind}", default: kind.to_s)

  def fin_sync_lifecycle(run)
    content_tag(:span, t("fin.sync.lifecycles.#{run.lifecycle}"),
      class: "badge #{LIFECYCLE_CLASSES.fetch(run.lifecycle, "text-bg-light")}")
  end

  def fin_sync_notice_class(notice) = NOTICE_ALERTS.fetch(notice.level, "alert-info")

  def fin_sync_time(time) = time && l(time.in_time_zone, format: "%d.%m.%Y %H:%M:%S")

  def fin_sync_state(state, scope: :run)
    content_tag(:span, t("fin.sync.states.#{scope}.#{state}"), class: "badge #{STATE_CLASSES.fetch(state, "text-bg-light")}")
  end

  # The state as an icon in its colour; the tooltip shows icon and text in that colour.
  def fin_sync_state_icon(state, scope: :run)
    text = t("fin.sync.states.#{scope}.#{state}")
    tone = "sync-tone-#{STATE_CLASSES.fetch(state, "text-bg-light").split.first.delete_prefix("text-bg-")}"
    icon = content_tag(:i, "", class: "fas #{STATE_ICONS.fetch(state, "fa-question")}", aria: {hidden: true})
    tip = content_tag(:span, safe_join([icon, text], " "), class: tone)
    content_tag(:span, icon, class: "wsjrdp-html-tip #{tone}", title: text, role: "img", aria: {label: text},
      data: {bs_title: tip.to_str, bs_custom_class: "wsjrdp-tip-light"})
  end

  ACTION_TONES = {"create" => "success", "update" => "changed", "restore" => "info", "remove" => "danger"}.freeze
  STATS_TONES = {"inserted" => "success", "updated" => "changed", "deleted" => "danger", "soft_deleted" => "warning"}.freeze

  # "2 neu · 1 geändert", each in its colour, one per line in a narrow cell -- or "keine".
  def fin_sync_counts(counts)
    fin_sync_toned_counts(Wsjrdp::Sync::Plan::ACTIONS.map { |action| [action, counts.to_h[action].to_i] },
      ACTION_TONES, "fin.sync.actions")
  end

  # The parts by their group in the tree: "Organisationsstruktur (Abteilungen,
  # Teams, Benutzer)"; groups apart by "; ".
  def fin_sync_selected_parts(keys)
    keys.group_by { |key| key.rpartition(".").first }.map do |group, members|
      parts = members.map { |key| fin_sync_part_label(key) }.join(", ")
      label = I18n.t("fin.sync.parts.#{group}._label", default: "")
      label.present? ? "#{label} (#{parts})" : parts
    end.join("; ")
  end

  def fin_sync_part_label(key) = Wsjrdp::Sync.part?(key) ? Wsjrdp::Sync.part(key).label : key

  # The class of a part; nil for a part no longer in the registry.
  def fin_sync_part_class(part) = Wsjrdp::Sync.part?(part.part_key) ? part.part_class : nil

  def fin_sync_runs_columns
    cells = {
      "id" => ->(run) { run.id },
      "started_at" => ->(run) { fin_sync_time(run.started_at) },
      "source" => ->(run) { fin_format_wsjrdp_sync_run_source(run) },
      "status" => ->(run) { safe_join([fin_sync_state_icon(run.status), (fin_sync_lifecycle(run) unless run.permanent?)].compact, " ") },
      "parts" => ->(run) { fin_sync_selected_parts(run.selected_parts) },
      "started_by" => ->(run) { run.started_by.to_s },
      "duration" => ->(run) { fin_sync_duration(run.duration_ms) },
      "written" => ->(run) { fin_sync_stats(run.modified_rows) }
    }
    Wsjrdp::Sync::Stats::KEYS.each { |key| cells[key] = ->(run) { run.modified_rows[key] } }
    Fin::SyncRunsColumns::COLUMNS.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end

  # "4 eingefügt · 2 geändert" -- or "–".
  # "2 eingefügt · 1 geändert", each in its colour -- or "keine".
  def fin_sync_stats(rows)
    fin_sync_toned_counts(Wsjrdp::Sync::Stats::KEYS.map { |key| [key, rows[key].to_i] }, STATS_TONES, "fin.sync.stats")
  end

  def fin_sync_toned_counts(counts, tones, scope)
    shown = counts.filter_map do |key, count|
      content_tag(:span, t("#{scope}.#{key}", count: count), class: "sync-tone-#{tones.fetch(key)}") if count.positive?
    end
    return content_tag(:span, t("fin.sync.no_changes"), class: "text-muted fw-light") if shown.empty?

    content_tag(:div, safe_join(shown, content_tag(:span, " · ", class: "sync-count-sep")), class: "sync-counts")
  end

  def fin_sync_parts_columns
    cells = {
      "part" => ->(part) { fin_sync_part_label(part.part_key) },
      "status" => ->(part) { fin_sync_state_icon(part.status, scope: :part) },
      "changes" => ->(part) { fin_sync_counts(part.counts) },
      "written" => ->(part) { fin_sync_stats(part.modified_rows) },
      "duration_ms" => ->(part) { fin_sync_ms(part.duration_ms) },
      "duration" => ->(part) { fin_sync_duration_muted(part.duration_ms) },
      "notices" => ->(part) { fin_sync_notice_counts(part.plan_object) }
    }
    Fin::SyncPartsColumns::COLUMNS.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end

  # One badge per level of the notices: how many records they name.
  def fin_sync_notice_counts(plan)
    by_level = plan.warnings.group_by(&:level)
    safe_join(Wsjrdp::Sync::Plan::LEVELS.filter_map do |level|
      notices = by_level[level] or next
      count = notices.sum { |notice| [notice.keys.size, 1].max }
      content_tag(:span, count, class: "badge #{NOTICE_BADGES.fetch(level)}",
        title: notices.map(&:message).join("\n"))
    end, " ")
  end

  # records: key id => its record (fin_sync_plan_records), a record
  # found is linked; model: the table the part writes.
  def fin_sync_changes_columns(records = {}, model = nil)
    cells = {
      "action" => ->(row) { t("fin.sync.action_names.#{row.change.action}") },
      "record" => ->(row) { fin_sync_change_record_link(row.change, fin_sync_row_record(row, records)) },
      "values" => ->(row) { fin_sync_target_chips(row, model) },
      "moss_status" => ->(row) { fin_sync_moss_status(row.moss_status) },
      "hints" => ->(row) { safe_join(row.notices.map { |notice| fin_sync_notice_badge(notice) }, " ") }
    }
    columns = Fin::SyncChangesColumns::COLUMNS.reject { |col| col.key == "moss_status" && !fin_sync_master_model?(model) }
    columns.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end

  def fin_sync_master_model?(model) = Fin::SyncChangesFilterSchema::MASTER_MODELS.include?(model&.name)

  # As Moss sends it: ACTIVE plain, DELETED orange, any other muted.
  def fin_sync_moss_status(status)
    return content_tag(:span, "–", class: "text-muted fw-light") if status.blank?
    return status if status == "ACTIVE"

    content_tag(:span, status, class: (status == Wsjrdp::Sync::NumberLinks::DELETED) ? "moss-status-deleted" : "text-muted fw-light")
  end

  # The record a row stands for: the one of its change, else the one its
  # change belongs to (the Moss user of a person).
  def fin_sync_row_record(row, records)
    records[fin_sync_key_id(row.change.key)] || (row.change.ref && records[fin_sync_key_id(row.change.ref)])
  end

  # Outlined, so they stand apart from the filled chips of the notices.
  TARGET_BADGES = {"new" => "border border-success text-success",
                   "changed" => "border border-primary text-primary",
                   "removed" => "border border-danger text-danger",
                   "unchanged" => "border text-muted"}.freeze

  # What a row writes, per model: "MossUser neu", "Person: 2 Felder neu",
  # "Person: 1 Feld geändert", ...
  def fin_sync_target_chips(row, model)
    chips = row.changes.flat_map { |change| fin_sync_change_chips(change, fin_sync_change_model_name(change, model)) }
    if fin_sync_ref_unchanged?(row)
      chips.unshift(fin_sync_target_badge("unchanged", t("fin.sync.targets.unchanged", model: fin_sync_model_label(model))))
    end
    safe_join(chips, " ")
  end

  def fin_sync_change_chips(change, name)
    case change.action
    when "create" then [fin_sync_target_badge("new", t("fin.sync.targets.created", model: name))]
    when "restore" then [fin_sync_target_badge("new", t("fin.sync.targets.restored", model: name))]
    when "remove" then [fin_sync_target_badge("removed", t("fin.sync.targets.removed", model: name))]
    else
      change.values.values.group_by { |(old, new)| fin_sync_field_state(old, new) }
        .sort_by { |state, _| TARGET_BADGES.keys.index(state) }
        .map { |state, fields| fin_sync_target_badge(state, t("fin.sync.targets.fields_#{state}", model: name, count: fields.size)) }
    end
  end

  # A field of an update: newly set, changed or removed.
  def fin_sync_field_state(old, new)
    if old.blank? then "new"
    elsif new.blank? then "removed"
    else
      "changed"
    end
  end

  def fin_sync_target_badge(state, text) = content_tag(:span, text, class: "badge text-wrap text-start #{TARGET_BADGES.fetch(state)}")

  # A row of a change whose own record (ref) has no change: the person of a
  # Moss user that stays as it is.
  def fin_sync_ref_unchanged?(row) = row.change.ref.present? && row.related.empty?

  # The model a change writes: its target. A change stored before targets
  # existed has none: then the person key, else the part's model.
  def fin_sync_change_model(change, model)
    return fin_sync_target_class(change.target) if change.target

    fin_sync_legacy_person_change?(change) ? Person : model
  end

  def fin_sync_target_class(name)
    klass = name.safe_constantize
    klass if klass.is_a?(Class) && klass < ActiveRecord::Base
  end

  def fin_sync_change_model_name(change, model)
    klass = fin_sync_change_model(change, model)
    klass ? fin_sync_model_label(klass) : (change.target || "?")
  end

  def fin_sync_model_label(klass) = klass ? klass.model_name.human : "?"

  # The jsonb column a change writes keys of, if any.
  def fin_sync_change_column(change)
    change.target ? change.target_column : ("additional_info" if fin_sync_legacy_person_change?(change))
  end

  def fin_sync_legacy_person_change?(change) = change.key.to_s.start_with?(Wsjrdp::Sync::MossApi::ListPart::PERSON_KEY)

  # A stored run can hold a notice code that has no label.
  def fin_sync_notice_badge(notice)
    content_tag(:span, t("fin.sync.notice_labels.#{notice.code}", default: notice.code), class: "badge #{NOTICE_BADGES.fetch(notice.level, "text-bg-info")}")
  end

  def fin_sync_timings_columns(run)
    clock = ->(time) { fin_sync_clock(time, run.started_at) }
    bold = ->(row, text) { row.part ? text : content_tag(:strong, text) }
    cells = {
      "phase" => ->(row) { bold.call(row, safe_join([t("fin.sync.timings.phases.#{row.phase}"), fin_sync_failed(row)].compact, " ")) },
      "step" => ->(row) { bold.call(row, row.part ? fin_sync_part_label(row.part) : t("fin.sync.timings.run")) },
      "started_at" => ->(row) { clock.call(row.started_at) },
      "finished_at" => ->(row) { clock.call(row.finished_at) },
      "duration_ms" => ->(row) { fin_sync_ms(row.duration_ms) },
      "duration" => ->(row) { fin_sync_duration_muted(row.duration_ms) }
    }
    Fin::SyncTimingsColumns::COLUMNS.map { |col| col.to_table_column(cell: cells.fetch(col.key)) }
  end

  # The time of day; with the date when it is not the one of `day`. The full
  # date and time on hover.
  def fin_sync_clock(time, day)
    return if time.nil?

    same = time.in_time_zone.to_date == day.in_time_zone.to_date
    content_tag(:span, l(time.in_time_zone, format: same ? "%H:%M:%S" : "%d.%m.%Y %H:%M:%S"),
      title: fin_sync_time(time))
  end

  # A phase that did not succeed: its status as a badge, the error on hover.
  def fin_sync_failed(row)
    return if row.status.nil? || row.status == Wsjrdp::Sync::Timing::SUCCEEDED

    css = (row.status == Wsjrdp::Sync::Timing::FAILED) ? "text-bg-danger" : "text-bg-warning"
    content_tag(:span, t("fin.sync.timings.statuses.#{row.status}"), class: "badge #{css}", title: row.error_message)
  end

  # "13.054 ms"
  def fin_sync_ms(ms) = ms && "#{number_with_delimiter(ms, delimiter: ".")} ms"

  # The readable duration beside the milliseconds, muted.
  def fin_sync_duration_muted(ms) = content_tag(:span, fin_sync_duration_readable(ms), class: "text-muted fw-light")

  # "10,3 s" or "2 min 5 s"; nothing under a second (the milliseconds say it).
  def fin_sync_duration_readable(ms)
    return if ms.nil? || ms < 1000
    return fin_sync_seconds(ms) if ms < 60_000

    "#{ms / 60_000} min #{(ms % 60_000) / 1000} s"
  end

  def fin_sync_duration(ms)
    return "–" if ms.nil?

    (ms < 1000) ? "#{ms} ms" : fin_sync_seconds(ms)
  end

  # "10,3 s"
  def fin_sync_seconds(ms) = "#{format("%.1f", ms / 1000.0).tr(".", ",")} s"

  # {key id => record} of the given keys: the rows of the part's table
  # by UUID, the numbers ("number:<number>") and the people ("person:<id>"). A record not (yet)
  # in its table is missing.
  def fin_sync_records(part, keys)
    part_class = fin_sync_part_class(part)
    return {} unless part_class.respond_to?(:records_for) && keys.any?

    person_key = Wsjrdp::Sync::MossApi::ListPart::PERSON_KEY
    person_keys, own = keys.map { |key| fin_sync_key_id(key) }.uniq.partition { |key| key.start_with?(person_key) }
    records = part_class.records_for(own)
    fin_sync_preload_owned_numbers(records.values)
    ids = person_keys.map { |key| key.delete_prefix(person_key).to_i }
    Person.where(id: ids).find_each { |person| records["#{person_key}#{person.id}"] = person } if ids.any?
    records
  end

  # The page of a record, nil when it has none.
  def fin_sync_record_path(record)
    case record
    when WsjrdpLedgerAccount then ledger_account_path(record.number)
    when WsjrdpCostCenter then cost_center_path(record.number)
    when WsjrdpPersonalAccount then personal_account_page_path(record)
    when WsjrdpFinAccount then wsjrdp_fin_account_path(record)
    when Person, MossUser, MossTeam, MossDepartment, MossDimension then polymorphic_path(record)
    when MossDimensionItem, MossExpenseAccount, MossSupplier then fin_sync_owned_number_path(record)
    end
  end

  # The association of a Moss record to the number it owns, where that
  # number has a page.
  OWNED_NUMBERS = {"MossDimensionItem" => :cost_center, "MossExpenseAccount" => :ledger_account,
                   "MossSupplier" => :personal_account}.freeze

  def fin_sync_owned_number_path(record)
    number = record.public_send(OWNED_NUMBERS.fetch(record.class.name))
    number && fin_sync_record_path(number)
  end

  def fin_sync_preload_owned_numbers(records)
    records.group_by { |record| OWNED_NUMBERS[record.class.name] }.each do |association, members|
      next unless association

      ActiveRecord::Associations::Preloader.new(records: members, associations: association).call
    end
  end

  # A notice whose items are all Moss records with their facts.
  def fin_sync_notice_table?(notice) = notice.items.any? && notice.items.values.all?(Hash)

  # The columns of a notice table in their order; a column shows when an item
  # fills it. "record" is the Moss record (or the row in Hitobito) by name.
  NOTICE_COLUMNS = %w[record moss_code moss_email moss_status status uuid number moss_name_before problem
    moss_bank_account moss_team_uuid moss_manager_uuid moss_team_lead_uuid moss_owner_uuid
    person people person_status contract_status person_moss_email same_name_moss_users].freeze
  NOTICE_RECORD_NAME_KEYS = %w[moss_name moss_first_name moss_last_name name].freeze

  # The records of a notice, one row each, from what the notice kept of them:
  # a row whose record or person is gone still shows. Linked where the record
  # is there. number_model: the table of the numbers.
  def fin_sync_notice_table(notice, records, number_model)
    items = notice.items.values
    columns = NOTICE_COLUMNS.select { |column| fin_sync_notice_column?(column, items) }
    now = NOW_COLUMNS[notice.code]
    people = Person.where(id: items.flat_map { |item| [item["person_id"], *Array(item["people"]).pluck("person_id")] }.compact)
      .index_by(&:id)
    numbers = (now && number_model) ? fin_sync_now_numbers(number_model, items) : {}
    rows = notice.items.map do |key, item|
      record = records[fin_sync_key_id(key)]
      cells = columns.map { |column| content_tag(:td, fin_sync_notice_cell(column, key, item, record, number_model, people)) }
      cells << fin_sync_now_cell(now, item, record, people, numbers) if now
      content_tag(:tr, safe_join(cells))
    end
    heads = columns.map { |column| content_tag(:th, fin_sync_notice_column_label(column, items)) }
    heads << fin_sync_now_head(now) if now
    head = content_tag(:tr, safe_join(heads))
    content_tag(:table, safe_join([content_tag(:thead, head), content_tag(:tbody, safe_join(rows))]),
      class: "table table-sm small mb-1 mt-1 sync-notice-table")
  end

  # The column of a notice that shows its records as they are now, not as
  # the run saw them, by the notice's code.
  NOW_COLUMNS = {"moss_user_without_contract" => "contract_mark", "person_without_moss_user" => "user_not_needed",
                 "person_without_moss_user_expected" => "user_not_needed", "without_person" => "person_now",
                 "without_person_deactivated" => "person_now", "moss_user_contract_ended" => "moss_user_now",
                 "booked_kept_active" => "number_status", "status_differs" => "account_status",
                 "name_changed" => "number_name", "several_candidates" => "number_owner"}.freeze

  def fin_sync_now_head(column)
    badge = content_tag(:span, t("fin.sync.now"), class: "badge sync-now-badge ms-1")
    content_tag(:th, safe_join([t("fin.sync.now_columns.#{column}"), badge]), class: "sync-now", title: t("fin.sync.now_title"))
  end

  def fin_sync_now_numbers(number_model, items)
    number_model.includes(:owner).where(number: items.filter_map { |item| item["number"] }).index_by(&:number)
  end

  def fin_sync_now_cell(column, item, record, people, numbers)
    person = people[item["person_id"]]
    number = numbers[item["number"]]
    body = case column
    when "contract_mark" then person && fin_sync_switch(Fin::SyncSwitch.fetch("moss_access_without_contract"), person)
    when "user_not_needed" then person && fin_sync_user_not_needed(person, item)
    when "person_now" then record.is_a?(MossUser) && fin_sync_person_now(record)
    when "moss_user_now" then fin_sync_moss_user_now(record, person)
    when "number_status" then number && fin_sync_switch(Fin::SyncSwitch.for_number(number.class), number)
    when "account_status" then record.is_a?(WsjrdpFinAccount) && fin_sync_switch(Fin::SyncSwitch.fetch("fin_account_active"), record)
    when "number_name" then number&.name
    when "number_owner" then number && (number.owner&.to_s || t("fin.sync.notice_facts.none"))
    end
    content_tag(:td, body.presence || content_tag(:span, "—", class: "text-muted"), class: "sync-now")
  end

  # The mark, and the person's Moss e-mail when it changed since the run.
  def fin_sync_user_not_needed(person, item)
    switch = fin_sync_switch(Fin::SyncSwitch.fetch("moss_user_not_needed"), person)
    return switch if person.moss_email.to_s == item["person_moss_email"].to_s

    email = content_tag(:span, t("fin.sync.now_email", email: person.moss_email.presence || t("fin.sync.notice_facts.none")),
      class: "text-muted small")
    safe_join([switch, email], tag.br)
  end

  # The user's person once it is linked, else whether it needs none.
  def fin_sync_person_now(user)
    return fin_sync_switch(Fin::SyncSwitch.fetch("person_not_needed"), user) unless user.person

    safe_join([personal_account_person(user.person), (wsjrdp_newtab_link(person_path(user.person)) if assoc_link?(user.person))].compact)
  end

  def fin_sync_moss_user_now(user, person)
    safe_join([(fin_sync_moss_status(user.moss_status) if user.is_a?(MossUser)),
      (format_person_contract_status(person) if person)].compact, " · ")
  end

  def fin_sync_switch_selector(switch, record) = ".sync-switch-#{switch.key}-#{record.id}"

  # The mark as it is now: a switch for who may change it, else its text.
  def fin_sync_switch(switch, record)
    on = switch.on?(record)
    text = content_tag(:span, switch.label(record), class: on ? "text-success" : "text-muted fw-light")
    body = if switch.allowed?(current_ability, record, !on)
      input = tag.input(type: "checkbox", class: "form-check-input sync-switch", checked: on, tabindex: -1,
        aria: {hidden: true})
      button_to(fin_sync_switch_path(switch.key, record), method: :patch, params: {on: on ? "0" : "1"}, form: {class: "d-inline"},
        class: "btn btn-link p-0 border-0 text-decoration-none d-inline-flex align-items-center gap-2",
        role: "switch", aria: {checked: on}, title: t("fin.sync.switches.#{switch.key}.#{on ? "turn_off" : "turn_on"}")) do
        safe_join([content_tag(:span, input, class: "form-check form-switch sync-switch-box"), text])
      end
    else
      text
    end
    content_tag(:span, body, class: "sync-switch-#{switch.key}-#{record.id}")
  end

  def fin_sync_notice_column?(column, items)
    case column
    when "record" then items.any? { |item| fin_sync_notice_record_name(item) || fin_sync_notice_user?(item) }
    when "uuid" then items.any? { |item| item["moss_code"].present? || fin_sync_notice_unnamed?(item) }
    when "person" then items.any? { |item| item["person_id"] }
    when "same_name_moss_users" then items.any? { |item| item.key?(column) }
    else items.any? { |item| item[column].present? }
    end
  end

  def fin_sync_notice_user?(item) = item.key?("moss_email") || item.key?("moss_first_name") || item.key?("moss_last_name")

  # An item the key alone names: no name and no person, and not a Moss user.
  def fin_sync_notice_unnamed?(item) = !fin_sync_notice_record_name(item) && !fin_sync_notice_user?(item) && !item["person_id"]

  def fin_sync_notice_column_label(column, items)
    column = "user" if column == "record" && items.any? { |item| fin_sync_notice_user?(item) }
    t("fin.sync.record_columns.#{column}")
  end

  def fin_sync_notice_cell(column, key, item, record, number_model, people)
    case column
    when "record" then fin_sync_notice_record_cell(key, item, record)
    when "moss_email" then item["moss_email"].presence && safe_join([item["moss_email"], wsjrdp_copy_icon(item["moss_email"])])
    when "moss_code" then content_tag(:span, item["moss_code"], class: fin_sync_code_class(item["moss_status"]))
    when "moss_status" then fin_sync_moss_status(item["moss_status"])
    when "uuid", "moss_team_uuid", "moss_manager_uuid", "moss_team_lead_uuid", "moss_owner_uuid"
      content_tag(:span, (column == "uuid") ? key : item[column], class: "text-muted fw-light font-monospace")
    when "number" then fin_sync_link(item["number"], fin_sync_number_path(number_model, item["number"]))
    when "problem" then fin_sync_number_problem(item["problem"])
    when "person" then item["person_id"] && fin_sync_notice_person_cell(item, people)
    when "people" then safe_join(Array(item["people"]).map { |facts| fin_sync_notice_person_cell(facts, people) }, tag.br)
    when "same_name_moss_users" then fin_sync_same_name_cell(item[column])
    when "status" then item[column].presence && t("activerecord.attributes.wsjrdp_fin_account.statuses.#{item[column]}", default: item[column])
    when "person_status" then Fin::PersonStatusHelper::STATUS_WORDS.fetch(item[column].to_s, item[column])
    when "contract_status" then Fin::PersonStatusHelper::CONTRACT_WORDS.fetch(item[column].to_s, item[column])
    else item[column]
    end
  end

  def fin_sync_notice_record_name(item)
    item["moss_name"].presence || [item["moss_first_name"], item["moss_last_name"]].compact_blank.join(" ").presence ||
      item["name"].presence
  end

  # The record by name, linked when it is there; a Moss user without a name by its UUID.
  def fin_sync_notice_record_cell(key, item, record)
    name = fin_sync_notice_record_name(item)
    name ||= moss_user_label(nil, key) if fin_sync_notice_user?(item) && Wsjrdp::Sync::Plan::UUID_PATTERN.match?(key.to_s)
    name && fin_sync_link(name, record && fin_sync_record_path(record))
  end

  # The person as the pages of personal accounts show it, or what the notice
  # kept of it when it is gone.
  def fin_sync_notice_person_cell(facts, people)
    person = people[facts["person_id"]]
    if person
      return safe_join([personal_account_person(person), (wsjrdp_newtab_link(person_path(person)) if assoc_link?(person))].compact)
    end

    safe_join([content_tag(:span, [facts["wsjrdp_role"], facts["person_id"]].compact_blank.join(" "), class: "text-muted fw-light"),
      facts["person_name"]].compact_blank, " ")
  end

  def fin_sync_same_name_cell(users)
    return content_tag(:span, t("fin.sync.notice_facts.none"), class: "text-muted fw-light") if users.blank?

    safe_join(users.map do |user|
      safe_join([fin_sync_notice_record_name(user) || moss_user_label(nil, user["moss_user_uuid"]),
        "(#{[user["moss_email"], user["moss_status"]].compact_blank.join(", ")})"], " ")
    end, tag.br)
  end

  def fin_sync_code_class(status) = ["font-monospace", ("moss-status-deleted" if status == Wsjrdp::Sync::NumberLinks::DELETED)].compact.join(" ")

  def fin_sync_number_problem(problem) = problem.presence && t("fin.sync.number_problems.#{problem}", default: problem.to_s)

  # The page of a number, nil when it has none or the number does not fit a path.
  def fin_sync_number_path(number_model, number)
    return unless number.present? && WsjrdpMasterNumber.regular?(number)

    case number_model&.name
    when "WsjrdpLedgerAccount" then ledger_account_path(number)
    when "WsjrdpCostCenter" then cost_center_path(number)
    when "WsjrdpPersonalAccount" then personal_account_path(number)
    end
  end

  # A name without a path is plain text.
  def fin_sync_link(name, path, **opts)
    return name unless path

    safe_join([link_to(name, path, **opts), wsjrdp_newtab_link(path)])
  end

  # A record of a notice on one line: its name, code, e-mail and status, then its facts.
  def fin_sync_notice_facts(item)
    person = item["person_id"] && [item["wsjrdp_role"], item["person_id"], item["person_name"]].compact_blank.join(" ")
    safe_join([fin_sync_notice_record_name(item), item["moss_code"], item["moss_email"],
      (fin_sync_moss_status(item["moss_status"]) if item["moss_status"]),
      (t("fin.sync.notice_facts.number", number: item["number"]) if item["number"]),
      (t("fin.sync.notice_facts.before", name: item["moss_name_before"]) if item["moss_name_before"]),
      fin_sync_number_problem(item["problem"]),
      (t("fin.sync.notice_facts.person", name: person) if person)].compact_blank, " · ")
  end

  # One record of a notice: when it is in its table, its name as a link
  # (with the new-tab icon), then muted "Status: …" and for a Moss user
  # "E-Mail: …", then what the notice says of it ("→ <reference>"); else the
  # notice's own text.
  def fin_sync_notice_item(record, text)
    return fin_sync_notice_facts(text) if text.is_a?(Hash)

    path = record && fin_sync_record_path(record)
    return text unless path

    return fin_sync_notice_person(record, path, text) if record.is_a?(Person)

    name = record.to_s
    email = record.try(:email).presence
    status = record.try(:moss_status) || record.try(:status)
    facts = [("Status: #{status}" if status.present?),
      ("E-Mail: #{email}" if email && email != name)].compact
    rest = text.to_s.split(" → ", 2)[1]
    safe_join([safe_join([link_to(name, path), wsjrdp_newtab_link(path)]),
      (content_tag(:span, facts.join(" · "), class: "text-muted") if facts.any?), ("→ #{rest}" if rest)].compact, " ")
  end

  # A person of a notice: the name linked, then what the notice says of them.
  def fin_sync_notice_person(person, path, text)
    rest = text.to_s.split(" · ", 2)[1]
    safe_join([link_to(person.to_s, path), wsjrdp_newtab_link(path),
      (content_tag(:span, rest, class: "text-muted ms-1") if rest)].compact)
  end

  # The fields of a run (fin/sync_runs/_fields).
  def fin_format_wsjrdp_sync_run_source(run) = t("fin.sync.sources.#{run.source}", default: run.source)

  def fin_format_wsjrdp_sync_run_status(run) = fin_sync_state(run.status)

  def fin_format_wsjrdp_sync_run_lifecycle(run) = fin_sync_lifecycle(run)

  def fin_format_wsjrdp_sync_run_selected_parts(run) = fin_sync_selected_parts(run.selected_parts)

  # "moss_api / wsjrdp_read · YAML", with the version when it is one.
  def fin_format_wsjrdp_sync_run_credential(run)
    return if run.account_key.blank?

    version = t("fin.sync.run.version", id: run.credential_id) if run.credential_id
    [[run.credential_kind, run.account_key].compact.join(" / "), run.credential_source, version].compact.join(" · ")
  end

  # The deadline matters only while a request works on the run.
  def fin_format_wsjrdp_sync_run_progress_deadline_at(run)
    fin_sync_time(run.progress_deadline_at) if [*WsjrdpSyncRun::BUSY, WsjrdpSyncRun::DELETING].include?(run.status)
  end

  %i[started_at confirmed_at warnings_confirmed_at finished_at].each do |attr|
    define_method(:"fin_format_wsjrdp_sync_run_#{attr}") { |run| fin_sync_time(run.public_send(attr)) }
  end

  # "13.054 ms", then muted "13,1 s" from a second on.
  def fin_format_wsjrdp_sync_run_duration_ms(run)
    return unless run.duration_ms.positive?

    readable = fin_sync_duration_readable(run.duration_ms)
    safe_join([fin_sync_ms(run.duration_ms), (fin_sync_duration_muted(run.duration_ms) if readable)].compact, " ")
  end

  def fin_format_wsjrdp_sync_run_stats(run) = run.modified_rows.any? ? fin_sync_stats(run.modified_rows) : nil

  # The people the changes of a plan name (person_id), in one query.
  def fin_sync_people(plan)
    ids = plan.changes.flat_map { |change| Array(change.values["person_id"]) }.compact.uniq
    ids.empty? ? {} : Person.where(id: ids).index_by(&:id)
  end

  # The records a part's notices and changes (and their refs) are about.
  def fin_sync_plan_records(part, plan)
    keys = plan.warnings.flat_map(&:keys) + plan.changes.flat_map { |change| [change.key, change.ref].compact }
    fin_sync_records(part, keys)
  end

  # What a notice says of a change's record: its item for the change's key,
  # else for the record the change belongs to (ref).
  def fin_sync_notice_text(notice, change)
    keys = [change.key, change.ref].compact.map { |key| fin_sync_key_id(key) }
    item = notice.items.find { |key, _| keys.include?(fin_sync_key_id(key)) }&.last
    item.is_a?(Hash) ? fin_sync_notice_facts(item) : item
  end

  # The label of a change, linked to its record when there is one.
  def fin_sync_change_record_link(change, record)
    path = record && fin_sync_record_path(record)
    return change.label unless path

    safe_join([link_to(change.label, path, data: {turbo_frame: "_top"}), wsjrdp_newtab_link(path)])
  end

  # The heading of a change's fields in its detail: the model, the record
  # (linked when there is one) and the table or column written.
  def fin_sync_change_heading(change, model, record)
    name = fin_sync_change_model_name(change, model)
    where = fin_sync_change_column(change) || model&.table_name
    label = record ? fin_sync_change_record_link(change, record) : change.label
    safe_join([name, label, (content_tag(:span, where, class: "text-muted") if where)].compact, " · ")
  end

  # A value of a change; a person id as a link to the person.
  def fin_sync_change_value(column, value, people)
    person = people[value] if column == "person_id"
    return fin_sync_value(value) unless person

    path = person_path(person)
    safe_join([link_to(person.to_s, path), wsjrdp_newtab_link(path),
      content_tag(:span, value, class: "text-muted ms-1")])
  end

  # A column of a change (Fin::SyncChangeRecord): the new value, or old → new,
  # then the chips of the notices about that column; labelled as on the
  # table's own pages, the column name as the label's tooltip.
  def fin_format_fields_of_fin_sync_change_record(record, column, _ctx)
    column = column.to_s
    value = record.change.values[column]
    parts = if record.create?
      [fin_sync_change_value(column, value, record.people)]
    else
      state = fin_sync_field_state(value.first, value.last)
      [(fin_sync_target_badge(state, t("fin.sync.targets.field_#{state}")) unless state == "changed"),
        fin_sync_change_value(column, value.first, record.people), "→",
        fin_sync_change_value(column, value.last, record.people)].compact
    end
    parts += record.notices(column).map { |notice| fin_sync_notice_badge(notice) }
    {value: safe_join(parts, " "), label: record.label(column), tooltip: column, blank: :empty}
  end

  # A value of a change as text.
  def fin_sync_value(value)
    case value
    when nil then content_tag(:span, "–", class: "text-muted")
    when Array then value.join(", ")
    else value.to_s
    end
  end
end
