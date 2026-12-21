# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync::MossApi
  # A part that copies one Moss list into its Moss table, and links each
  # number of a master-data table to the record that owns it
  # (Wsjrdp::Sync::NumberLinks). The link changes are keyed "number:<number>".
  class MasterPart < ListPart
    NUMBER_KEY = "number:"
    self.extra_statuses = %w[DEACTIVATED DELETED].freeze
    self.notice_fields = {"name_changed" => "name"}.freeze
    # The table of the numbers.
    class_attribute :number_model, instance_writer: false
    # The columns besides number, name, status and moss_uuid a new number row gets.
    class_attribute :new_number_values, instance_writer: false, default: {}.freeze

    # The number a Moss code gives, nil when it gives none.
    def self.number(code) = number_model.number_from(code)

    # What a code needs to be a number of the table, as a sentence.
    def self.number_rule
      I18n.t("fin.sync.number_rules.#{number_model.model_name.i18n_key}", **number_model.number_rule_values)
    end

    # Keys in lower case: Moss UUIDs, and "number:<number>" for the number rows.
    def self.records_for(keys)
      numbers, uuids = keys.map(&:to_s).partition { |key| key.start_with?(NUMBER_KEY) }
      records = super(uuids)
      return records if numbers.empty?

      number_model.where(number: numbers.map { |key| key.delete_prefix(NUMBER_KEY) })
        .find_each { |row| records["#{NUMBER_KEY}#{row.number}"] = row }
      records
    end

    private

    def attributes(record)
      {moss_organisation_uuid: record["organisationId"], code: record["code"], name: text(record["name"]),
       moss_status: record["status"], moss_created_at: instant(record["createTime"]),
       moss_updated_at: instant(record["updateTime"])}.merge(uuid_column => record["id"]).merge(more_attributes(record))
    end

    def more_attributes(_record) = {}

    def label(record) = [record["code"], record["name"]].compact_blank.join(" ").presence || record[uuid_column]

    def side_changes(_records, table, moss_changes)
      links(table, moss_changes).links.map do |link|
        values = (link.action == "create") ? new_number_values.merge(link.values) : link.values
        name = (link.action == "create") ? values["name"] : link.values.dig("name", 1) || number_rows[link.number]&.name
        Wsjrdp::Sync::Plan::Change.new(action: link.action, key: "#{NUMBER_KEY}#{link.number}",
          label: [link.number, name].compact_blank.join(" "), values: values.as_json, target: number_model.name)
      end
    end

    def links(table, moss_changes)
      @links ||= {}
      @links[moss_changes.map(&:to_h)] ||= Wsjrdp::Sync::NumberLinks.new(candidates(table, moss_changes),
        number_rows.values, number_of: ->(code) { self.class.number(code) }, booked: booked_numbers).call
    end

    def booked_numbers = @booked_numbers ||= number_model.booked_numbers

    def number_rows
      @number_rows ||= number_model.pluck(:number, :moss_uuid, :status, :name)
        .to_h { |row| [row.first, Wsjrdp::Sync::NumberLinks::Row.new(*row)] }
    end

    # The records as the table holds them once the Moss changes are written,
    # with the Moss status they had before.
    def candidates(table, moss_changes)
      states = table.existing.transform_values do |row|
        {"code" => row.code, "name" => row.name, "moss_status" => row.moss_status, "removed" => row.removed_from_moss?}
      end
      before = states.transform_values { |state| state["removed"] ? Wsjrdp::Sync::NumberLinks::DELETED : state["moss_status"] }
      moss_changes.each do |change|
        values = (change.action == "create") ? change.values : change.values.transform_values(&:last)
        state = (states[change.key] ||= {}).merge!(values.slice("code", "name", "moss_status"))
        state["removed"] = change.action == "remove" || (change.action != "restore" && state["removed"])
      end
      states.map do |uuid, state|
        Wsjrdp::Sync::NumberLinks::Candidate.new(uuid: uuid, code: state["code"], name: state["name"],
          moss_status: state["moss_status"], removed: state["removed"] || false, status_before: before[uuid])
      end
    end

    # Number rows first freed of the UUIDs that move, so the unique index holds.
    def apply_side_changes(changes)
      created, updated = changes.partition { |change| change.action == "create" }
      moving = updated.select { |change| change.values.key?("moss_uuid") }.map { |change| number_of(change) }
      number_model.where(number: moving).update_all(moss_uuid: nil) if moving.any?
      stats = Wsjrdp::Sync::Stats.new
      stats.add("inserted", number_model.insert_all!(created.map(&:values)).length) if created.any?
      updated.each do |change|
        stats.add("updated", number_model.where(number: number_of(change))
          .update_all(change.values.transform_values(&:last).merge("updated_at" => context.now)))
      end
      stats
    end

    def number_of(change) = change.key.delete_prefix(NUMBER_KEY)

    def notices(records, changes, table)
      result = links(table, changes.reject { |change| SIDE_KEY.match?(change.key.to_s) })
      live = live_records(records)
      super + [important("several_candidates", tie_items(result.ties, live), table: self.class.label),
        hint("code_is_no_number", no_number_items(live.slice(*result.without_number)),
          table: self.class.label, rule: self.class.number_rule),
        important("name_changed", name_changes(changes, result.owners.slice(*live.keys), live), table: self.class.label),
        hint("booked_kept_active", kept_active_items(result.kept_active, records), table: self.class.label)]
        .reject { |notice| notice.keys.empty? }
    end

    # The facts of a record a notice names, without the blank ones.
    def notice_item(record, **facts)
      {"moss_name" => text(record["name"]), "moss_code" => text(record["code"]), "moss_status" => record["status"]}
        .merge(facts.stringify_keys).compact_blank
    end

    def no_number_items(records)
      records.transform_values { |record| notice_item(record, problem: self.class.number_model.number_problem(record["code"])) }
    end

    # {lower-case UUID => record} of the records Moss lists as ACTIVE or DEACTIVATED.
    def live_records(records)
      records.select { |record| Wsjrdp::Sync::NumberLinks::TIERS.first(2).include?(record["status"]) }
        .index_by { |record| record["id"].to_s.downcase }
    end

    # {UUID => item with the number} of the live records of a tie.
    def tie_items(ties, live)
      ties.flat_map { |tie| tie.uuids.filter_map { |uuid| [uuid, notice_item(live[uuid], number: tie.number)] if live[uuid] } }.to_h
    end

    # {UUID => item with the number} of the owners whose booked number stays active.
    def kept_active_items(kept_active, records)
      by_uuid = records.index_by { |record| record["id"].to_s.downcase }
      kept_active.to_h { |uuid, number| [uuid, notice_item(by_uuid[uuid] || {"status" => Wsjrdp::Sync::NumberLinks::DELETED}, number: number)] }
    end

    # {UUID => item with the number and the name before} of the owners Moss renames.
    def name_changes(changes, owners, live)
      changes.select { |change| change.action == "update" && owners.key?(change.key) && change.values["name"]&.first.present? }
        .to_h { |change| [change.key, notice_item(live[change.key], number: owners[change.key], moss_name_before: change.values["name"].first)] }
    end
  end
end
