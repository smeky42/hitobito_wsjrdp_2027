# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossCsv
  # A Moss export into the Moss table of its API part. A row finds its
  # record by code among the records neither removed nor DELETED, and
  # writes it only when exactly one matches. It never adds a record and
  # never touches a number row.
  class MasterRecords < FilePart
    DELETED = "DELETED"

    # The API part that fills the table; writing takes its lock too.
    class_attribute :api_part_class, instance_writer: false
    # {field => column} only the file fills: a blank cell clears the column.
    class_attribute :own_columns, instance_writer: false, default: {}.freeze
    # {field => column} the API fills too: a blank cell keeps the column.
    class_attribute :shared_columns, instance_writer: false, default: {"name" => "name"}.freeze
    # Whether the field "manager" names the person in manager_person_id.
    class_attribute :links_manager, instance_writer: false, default: false

    def self.model = api_part_class.model

    def self.relation = model.all

    def self.records_for(keys) = api_part_class.records_for(keys)

    def self.lock_keys = [api_part_class.key, key]

    def plan(data)
      changes = unique_rows(rows(data)).filter_map { |code, row| change(code, row) }
      Wsjrdp::Sync::Plan.new(changes: changes, warnings: notices)
    end

    def apply(_data, plan)
      plan.changes.each do |change|
        self.class.model.where(uuid_column => change.key)
          .update_all(change.values.transform_values(&:last).merge("updated_at" => context.now))
      end
      Wsjrdp::Sync::Stats.new.add("updated", plan.changes.size)
    end

    private

    def uuid_column = api_part_class.uuid_column

    def code(row) = row["number"].to_s.strip

    # {code => row}: the first row of a code.
    def unique_rows(rows)
      blank, coded = rows.partition { |row| code(row).empty? }
      collect(:warning, "csv_no_record", blank.to_h { |row| [row_label(row), notice_item(row)] })
      groups = coded.group_by { |row| code(row) }
      collect(:important, "csv_duplicate_code", groups.select { |_, same| same.size > 1 }.transform_values { |same| notice_item(same.first) })
      groups.transform_values(&:first)
    end

    def change(code, row)
      found = records[code] || []
      return collect(:warning, found.empty? ? "csv_no_record" : "csv_several_records", {code => notice_item(row)}) unless found.one?

      record = found.first
      diff = wanted(row, record).filter_map { |column, value| [column, [record[column], value]] unless record[column] == value }.to_h
      return if diff.empty?

      Wsjrdp::Sync::Plan::Change.new(action: "update", key: record[uuid_column].to_s.downcase, label: row_label(row),
        values: diff.as_json, target: self.class.model.name)
    end

    def wanted(row, record)
      values = shared_columns.filter_map { |field, column| [column, row[field]] if row[field].present? }.to_h
      own_columns.each { |field, column| values[column] = row[field].presence if row.key?(field) }
      values["manager_person_id"] = manager_person_id(row["manager"].presence, record) if links_manager && row.key?("manager")
      values["other_moss_columns"] = other_moss_columns(row, record) if row.key?(Wsjrdp::MossCsv::Columns::OTHER_COLUMNS)
      values
    end

    # An unchanged name keeps the person set before, also none set by hand; a
    # new name looks for one.
    def manager_person_id(name, record)
      return record.manager_person_id if name == record.manager_name

      name && manager_match.person_id(name)
    end

    # The file's columns set their key, a blank cell removes it; other keys stay.
    def other_moss_columns(row, record)
      blank, filled = row[Wsjrdp::MossCsv::Columns::OTHER_COLUMNS].partition { |_, value| value.blank? }
      record.other_moss_columns.to_h.except(*blank.map(&:first)).merge(filled.to_h)
    end

    # {trimmed code => [record, …]} of the records neither removed nor DELETED.
    def records
      @records ||= self.class.relation.in_moss.where(self.class.model.arel_table[:moss_status].is_distinct_from(DELETED))
        .to_a.group_by { |record| record.code.to_s.strip }
    end

    def manager_match = @manager_match ||= ManagerMatch.new(Person.pluck(:id, :first_name, :last_name))

    def row_label(row) = [row["number"], row["name"]].compact_blank.join(" ").presence || "?"

    # What a notice keeps of a row of the export, without the blank facts.
    def notice_item(row) = {"moss_code" => row["number"].to_s.strip, "moss_name" => row["name"]}.compact_blank

    def collect(level, code, items)
      (collected[[level, code]] ||= {}).merge!(items) if items.any?
      nil
    end

    def collected = @collected ||= {}

    def notices
      collected.map { |(level, code), items| send(level, code, items, table: self.class.label) }
    end

    # The items of the cost center dimension.
    class CostCenters < MasterRecords
      self.key = "moss_csv.cost_centers"
      self.csv_kind = :moss_cost_centers
      self.api_part_class = Wsjrdp::Sync::MossApi::CostCenters
      self.own_columns = {"manager" => "manager_name"}.freeze
      self.links_manager = true

      def self.relation = MossDimensionItem.cost_centers
    end

    # The items of the cost carrier dimension.
    class CostCarriers < CostCenters
      self.key = "moss_csv.cost_carriers"
      self.csv_kind = :moss_cost_carriers
      self.api_part_class = Wsjrdp::Sync::MossApi::Spheres

      def self.relation = MossDimensionItem.cost_carriers
    end

    # The expense accounts; the file's columns without a field go to
    # other_moss_columns.
    class ExpenseAccounts < MasterRecords
      self.key = "moss_csv.expense_accounts"
      self.csv_kind = :moss_expense_accounts
      self.api_part_class = Wsjrdp::Sync::MossApi::LedgerAccounts
      self.own_columns = {"category" => "category"}.freeze
    end
  end
end
