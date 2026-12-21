# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync
  # Compares a list from Moss with a table keyed by Moss UUID that has
  # last_seen_at and moss_removed_at (MossSyncedRecord), and writes the
  # difference. A row Moss no longer returns is marked, never deleted; a
  # row that comes back is restored. Given a relation, it compares, removes
  # and counts only the rows of the relation.
  class MossTable
    # rows: {uuid => attributes}, as the table's columns, the UUID included.
    # placeholders: rows Moss does not list but that are wanted. They are
    # made once, marked removed and never seen. A row already in the table
    # gets their attributes when it is removed.
    # removed: attributes every row gets when it is removed.
    def initialize(relation, uuid_column, rows, placeholders: {}, removed: {})
      @relation = relation.all
      @model = @relation.klass
      @uuid_column = uuid_column.to_s
      @removed = cast(removed.stringify_keys)
      @rows = cast_rows(rows)
      @placeholders = cast_rows(placeholders).reject { |uuid, _| @rows.key?(uuid) }
    end

    def existing = @existing ||= @relation.index_by { |record| record[@uuid_column] }

    # The changes; label gives the text shown for a record or attributes.
    def changes(&label)
      seen = @rows.filter_map do |uuid, attributes|
        row = existing[uuid]
        next change("create", uuid, label.call(attributes), attributes) if row.nil?

        diff = attributes.filter_map { |column, value| [column, [row[column], value]] unless row[column] == value }.to_h
        action = if row.moss_removed_at then "restore"
        elsif diff.any? then "update"
        end
        change(action, uuid, label.call(row), diff) if action
      end
      removed = existing.values.select { |row| row.moss_removed_at.nil? && !@rows.key?(row[@uuid_column]) }
        .map { |row| change("remove", row[@uuid_column], label.call(row), removed_values(row)) }
      placeholders = @placeholders.except(*existing.keys)
        .map { |uuid, attributes| change("create", uuid, label.call(attributes), attributes) }
      (seen + placeholders + removed).map { |change| change.with(values: change.values.as_json) }
    end

    def change(action, key, label, values)
      Plan::Change.new(action: action, key: key, label: label, values: values, target: @model.name)
    end

    # Writes the changes in a few statements however many rows, with the
    # cast values, and marks every row Moss returned as seen. Returns the
    # rows written (Wsjrdp::Sync::Stats); marking as seen does not count.
    def apply(changes, now)
      by_action = changes.group_by(&:action)
      created, placeholders = by_action.fetch("create", []).partition { |change| @rows.key?(change.key) }
      rows = lambda do |changes, source, extra = {}|
        changes.map { |change| source.fetch(change.key).merge(extra) }
      end
      stats = Stats.new
      stats.add("inserted", @model.insert_all!(rows.call(created, @rows, "last_seen_at" => now)).length) if created.any?
      if placeholders.any?
        stats.add("inserted", @model.insert_all!(rows.call(placeholders, @placeholders, "moss_removed_at" => now)).length)
      end
      stats.add("updated", @model.upsert_all(rows.call(by_action["update"], @rows), unique_by: @uuid_column).length) if by_action["update"]
      if by_action["restore"]
        stats.add("updated", @model.upsert_all(rows.call(by_action["restore"], @rows, "moss_removed_at" => nil), unique_by: @uuid_column).length)
      end
      by_action.fetch("remove", []).group_by { |change| change.values.transform_values(&:last) }.each do |values, removed|
        stats.add("soft_deleted", @model.where(@uuid_column => removed.map(&:key))
          .update_all(cast(values).merge("moss_removed_at" => now, "updated_at" => now)))
      end
      @model.where(@uuid_column => @rows.keys).update_all(last_seen_at: now)
      stats
    end

    # How many rows are in Moss now (in the table, not marked removed).
    def current_count = existing.values.count { |row| row.moss_removed_at.nil? }

    private

    def removed_values(row)
      @removed.merge(@placeholders.fetch(row[@uuid_column], {}).except(@uuid_column))
        .filter_map { |column, value| [column, [row[column], value]] unless row[column] == value }.to_h
    end

    def cast_rows(rows)
      uuid = @model.type_for_attribute(@uuid_column)
      rows.to_h { |key, attributes| [uuid.cast(key), cast(attributes.stringify_keys)] }
    end

    def cast(attributes) = attributes.to_h { |column, value| [column, @model.type_for_attribute(column).cast(value)] }
  end
end
