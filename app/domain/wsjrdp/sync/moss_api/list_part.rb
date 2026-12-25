# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync::MossApi
  # A part that copies one Moss list into one table keyed by Moss UUID
  # (Wsjrdp::Sync::MossTable). A subclass names the list, the table and how
  # a record maps onto its columns, and may add notices and changes to other
  # tables (side changes, keyed "<prefix>:<id>").
  class ListPart < Wsjrdp::Sync::Part
    self.source = KIND
    # Removing every row, or more than this share and MANY_REMOVED_MIN, is a
    # warning: Moss may have answered too little.
    MANY_REMOVED_SHARE = 0.1
    MANY_REMOVED_MIN = 5
    # The key prefix of a change to a person.
    PERSON_KEY = Wsjrdp::Sync::PersonInfoChanges::PERSON_KEY
    # The key of a side change; a Moss UUID has no colon.
    SIDE_KEY = /\A[a-z_]+:/

    class_attribute :path, :model, :uuid_column, instance_writer: false
    # The column a notice is about, by its code: its chip stands at that
    # column's value in a change's detail.
    class_attribute :notice_fields, instance_writer: false, default: {}.freeze
    # Records per request. The organisation lists allow 1000 (OpenAPI spec),
    # so they come in one page: no offset paging, no repeated records.
    class_attribute :page_size, instance_writer: false, default: 1000
    # The order of the first pass and of the second.
    class_attribute :sort_orders, instance_writer: false, default: %w[name -name].freeze
    # Statuses fetched each by itself besides the whole list, so a record
    # Moss leaves out of the whole list still comes.
    class_attribute :extra_statuses, instance_writer: false, default: [].freeze
    # The warning when many rows would go.
    class_attribute :many_removed_code, instance_writer: false, default: "many_removed"

    def self.data_name = path.split("/").last

    # {lower-case key => record} of the given change and notice keys.
    def self.records_for(keys)
      model.where(uuid_column => keys).index_by { |record| record[uuid_column].to_s.downcase }
    end

    def fetch(client) = list_data(**read(client, path))

    def plan(data)
      records = records(data)
      table = table(records)
      changes = table.changes { |record| label(record) }
      notices = []
      unless complete?(data)
        placeholders = placeholders(records)
        changes = changes.reject { |change| change.action == "remove" || placeholders.key?(change.key) }
        notices << warning("incomplete", {}, table: self.class.label, received: records.size,
          total: data.dig("paging", "total_items"))
      end
      changes += side_changes(records, table, changes)
      Wsjrdp::Sync::Plan.new(changes: changes, warnings: notices + notices(records, changes, table))
    end

    # The rows written (Wsjrdp::Sync::Stats).
    def apply(data, plan)
      side, own = plan.changes.partition { |change| SIDE_KEY.match?(change.key.to_s) }
      table(records(data)).apply(own, context.now).merge!(apply_side_changes(side))
    end

    private

    def data_name = self.class.data_name

    def list_data(records:, total:, passes:)
      {data_name => records, "paging" => {"total_items" => total, "received" => records.size, "passes" => passes}}
    end

    # The total is Moss's total of the whole list, or the records found if
    # more, plus what each status list still misses, so a gap in any list
    # shows as incomplete. Without a total of the whole list there is none.
    def read(client, path)
      lists = [{}, *extra_statuses.map { |status| {status: status} }].map { |filter| fetch_list(client, path, filter) }
      whole, *extra = lists
      records = unique(lists.flat_map { |list| list[:records] })
      total = ([whole[:total], records.size].max + extra.sum { |list| list[:missing] } if whole[:total])
      {records: records, total: total, passes: lists.sum { |list| list[:passes] }}
    end

    # One pass may repeat a record and skip another (offset paging); when
    # records are missing, a pass in the other order fills in.
    def fetch_list(client, path, filter)
      first, second = sort_orders
      first_pass = client.list(path, params: {sort: first, **filter}, page_size: page_size)
      records = unique(first_pass.to_a)
      total = first_pass.total_items
      again = total && records.size < total
      records = unique(records + client.all(path, params: {sort: second, **filter}, page_size: page_size)) if again
      {records: records, total: total, missing: total ? [total - records.size, 0].max : 0, passes: again ? 2 : 1}
    end

    def records(data) = Array(data[data_name])

    def unique(records) = records.uniq { |record| record["id"] }

    def instant(text) = text.presence && Wsjrdp::InstantInput.parse(text)

    # Without spaces at either end; nil when nothing is left.
    def text(value) = value&.to_s&.strip.presence

    # Whether Moss gave every record it said it has.
    def complete?(data)
      total = data.dig("paging", "total_items")
      total.nil? || records(data).size >= total
    end

    def table(records)
      rows = records.to_h { |record| [record["id"], attributes(record)] }
      Wsjrdp::Sync::MossTable.new(relation, uuid_column, rows, placeholders: placeholders(records), removed: removed_attributes)
    end

    # The rows of the table this part compares, removes and counts.
    def relation = model.all

    # {UUID => attributes} of rows wanted although Moss does not list them.
    def placeholders(_records) = {}

    # {column => value} every row gets when Moss stops listing it.
    def removed_attributes = {}

    # Changes besides the table, keyed "<prefix>:<id>"; moss_changes: the
    # changes the table gets.
    def side_changes(_records, _table, _moss_changes) = []

    # The rows the side changes wrote (Wsjrdp::Sync::Stats).
    def apply_side_changes(_changes) = Wsjrdp::Sync::Stats.new

    # {column => value} of one Moss record.
    def attributes(_record) = raise(NotImplementedError)

    # The text shown for a record (its attributes or its row).
    def label(_record) = raise(NotImplementedError)

    def notices(records, changes, table)
      removed = changes.select { |change| change.action == "remove" }
      current = table.current_count
      many = removed.size > MANY_REMOVED_MIN && removed.size > current * MANY_REMOVED_SHARE
      return [] if removed.empty? || (removed.size != current && !many)

      [warning(many_removed_code, removed.to_h { |change| [change.key, {"name" => change.label}] }, table: self.class.label)]
    end

    # The UUIDs of another part: what this run fetched, else its rows in
    # Moss; so writing an earlier part never changes a later part's plan.
    def known(model, uuid_column, part_key, data_name)
      fetched = context.data_of(part_key)
      return Set.new(Array(fetched[data_name]).pluck("id")) if fetched

      Set.new(model.in_moss.pluck(uuid_column))
    end

    # {key => "label → reference"} of the records whose field names nothing known.
    def dangling(records, field, known)
      records.select { |record| record[field] && !known.include?(record[field]) }
        .to_h { |record| [record["id"], notice_item(record).merge("moss_#{field.delete_suffix("Id").underscore}_uuid" => record[field])] }
    end

    # {team UUID => name}: what this run fetched, else the table.
    def team_names
      @team_names ||= context.data_of(Teams.key)&.dig(Teams.data_name)&.to_h { |team| [team["id"], text(team["name"])] } ||
        MossTeam.in_moss.pluck(:moss_team_uuid, :name).to_h
    end

    def items(records) = records.to_h { |record| [record["id"], notice_item(record)] }

    # What a notice keeps of a Moss record, without the blank facts.
    def notice_item(record) = {"moss_name" => text(record["name"]), "moss_status" => record["status"]}.compact_blank
  end
end
