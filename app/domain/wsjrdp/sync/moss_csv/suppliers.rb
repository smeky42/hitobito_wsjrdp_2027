# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossCsv
  # The supplier list (suppliers.csv) into wsjrdp_personal_accounts, matched
  # by number: account holder, type and the verifier, which the Moss API does
  # not give. The CSV is no complete list: accounts it lacks stay.
  #
  # A number not in the table is looked up in the Moss API (read only); with
  # exactly one Moss supplier of that number the account is created as the
  # Moss API part writes it, else the plan says why not.
  class Suppliers < FilePart
    self.key = "moss_csv.suppliers"
    self.csv_kind = :moss_suppliers

    OTHER_MOSS_COLUMN_TITLES = {"verifier" => "Verifier"}.freeze

    def self.model = WsjrdpPersonalAccount

    def self.records_for(keys) = WsjrdpPersonalAccount.where(number: keys).index_by(&:number)

    def fetch(input)
      data = super
      numbers = new_numbers(rows(data))
      return data if numbers.empty?

      data.merge("lookup" => lookup(input, numbers))
    end

    def plan(data)
      lookup = data["lookup"] || {}
      changes = unique_rows(rows(data)).filter_map { |number, row| change(number, row, lookup) }
      Wsjrdp::Sync::Plan.new(changes: changes, warnings: notices)
    end

    def apply(_data, plan)
      created, updated = plan.changes.partition { |change| change.action == "create" }
      stats = Wsjrdp::Sync::Stats.new
      stats.add("inserted", WsjrdpPersonalAccount.insert_all!(created.map(&:values)).length) if created.any?
      updated.each do |change|
        WsjrdpPersonalAccount.where(number: change.key)
          .update_all(change.values.transform_values(&:last).merge("updated_at" => context.now))
      end
      stats.add("updated", updated.size)
    end

    def applied = api_part.applied

    private

    def creditor_number(value) = Wsjrdp::Sync::MossApi::Suppliers.number(value)

    def new_numbers(rows)
      numbers = rows.filter_map { |row| creditor_number(row["number"]) }.to_set
      numbers - WsjrdpPersonalAccount.where(number: numbers.to_a).pluck(:number)
    end

    # The Moss suppliers of these numbers; nothing else of the list is kept.
    def lookup(input, numbers)
      return {"done" => false} unless input.lookup_possible?

      suppliers = api_part.fetch(input.client)[Wsjrdp::Sync::MossApi::Suppliers.data_name]
      {"done" => true, "suppliers" => suppliers.select { |supplier| numbers.include?(creditor_number(supplier["code"])) }}
    end

    # {number => row}: the first row of a number; a row without a valid
    # creditor number is left out.
    def unique_rows(rows)
      invalid, valid = rows.partition { |row| creditor_number(row["number"]).nil? }
      collect("csv_invalid_number", invalid.map { |row| row_label(row) }.index_with(&:itself))
      groups = valid.group_by { |row| creditor_number(row["number"]) }
      collect("csv_duplicate_number", groups.select { |_, same| same.size > 1 }.transform_values { |same| row_label(same.first) })
      groups.transform_values(&:first)
    end

    def change(number, row, lookup)
      account = existing[number]
      account ? update(row, account) : create(number, row, lookup)
    end

    def update(row, account)
      wanted = csv_columns(row, account.other_moss_columns)
      diff = wanted.filter_map { |column, value| [column, [account[column], value]] unless account[column] == value }.to_h
      return if diff.empty?

      Wsjrdp::Sync::Plan::Change.new(action: "update", key: account.number, label: row_label(row), values: diff.as_json,
        target: self.class.model.name)
    end

    def create(number, row, lookup)
      return important_for(number, row, "supplier_not_looked_up") unless lookup["done"]

      found = Array(lookup["suppliers"]).select { |supplier| creditor_number(supplier["code"]) == number }
      return important_for(number, row, found.empty? ? "no_moss_supplier" : "several_moss_suppliers") unless found.one?
      return important_for(number, row, "moss_supplier_with_other_number") if moss_uuids.include?(found.first["id"].to_s.downcase)

      values = api_part.account_attributes(found.first).stringify_keys.merge(csv_columns(row, {}))
      Wsjrdp::Sync::Plan::Change.new(action: "create", key: number, label: row_label(row), values: values.as_json,
        target: self.class.model.name)
    end

    # The columns the file sets; other_moss_columns keeps the keys of other
    # sources and of columns the file lacks.
    def csv_columns(row, other_moss_columns)
      file_columns = OTHER_MOSS_COLUMN_TITLES.slice(*row.keys)
      values = file_columns.to_h { |field, title| [title, row[field]] }.compact_blank
      other = other_moss_columns.to_h.except(*file_columns.values).merge(values)
      {"moss_account_holder_name" => row["account_holder_name"].presence, "moss_type" => row["type"].presence,
       "other_moss_columns" => other}
    end

    def api_part = @api_part ||= Wsjrdp::Sync::MossApi::Suppliers.new(context)

    def existing = @existing ||= WsjrdpPersonalAccount.all.index_by(&:number)

    def moss_uuids = @moss_uuids ||= existing.each_value.filter_map(&:moss_uuid).to_set

    def row_label(row) = [row["number"], row["name"]].compact_blank.join(" ")

    def important_for(number, row, code)
      collect(code, {number => row_label(row)})
      nil
    end

    def collect(code, items) = items.empty? ? nil : (collected[code] ||= {}).merge!(items)

    def collected = @collected ||= {}

    def notices = collected.map { |code, items| important(code, items) }
  end
end
