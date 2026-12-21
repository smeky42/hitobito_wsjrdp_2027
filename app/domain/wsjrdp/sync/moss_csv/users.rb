# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossCsv
  # The user list (users.csv) into moss_users, matched by e-mail (ignoring
  # case): the phone, and whether a bank account is set (only the German
  # export has that column). The person of the user gets moss_phone, with a
  # PaperTrail version. The CSV is no complete list: users it lacks stay.
  #
  # A user not in moss_users who is active or invited is looked up in the
  # Moss API (read only); with exactly one such Moss user of that e-mail the
  # row is created from the API, else the plan says why not.
  class Users < FilePart
    include Wsjrdp::Sync::PersonInfoChanges

    self.key = "moss_csv.users"
    self.csv_kind = :moss_users
    self.notice_fields = {"invalid_bank_account" => "has_bank_account"}.freeze

    LOOKUP_STATUSES = [MossUser::STATUS_ACTIVE, MossUser::STATUS_INVITED].freeze
    BANK_ACCOUNT = {"Ja" => true, "Nein" => false, "" => nil}.freeze

    def self.model = MossUser

    def self.lock_keys = [Wsjrdp::Sync::MossApi::Users.key, key]

    def self.records_for(keys) = MossUser.where(moss_user_uuid: keys).index_by { |user| user.moss_user_uuid.to_s.downcase }

    def fetch(input)
      data = super
      emails = new_emails(rows(data))
      return data if emails.empty?

      data.merge("lookup" => lookup(input, emails))
    end

    def plan(data)
      rows = unique_rows(rows(data))
      lookup = data["lookup"] || {}
      changes = rows.filter_map { |row| user_change(row, lookup) }
      Wsjrdp::Sync::Plan.new(changes: changes + phone_changes(rows, changes), warnings: notices)
    end

    def apply(_data, plan)
      people, own = plan.changes.partition { |change| person_change?(change) }
      created, updated = own.partition { |change| change.action == "create" }
      stats = Wsjrdp::Sync::Stats.new
      if created.any?
        rows = created.map { |change| {"person_not_needed" => false}.merge(change.values, "last_seen_at" => context.now) }
        stats.add("inserted", MossUser.insert_all!(rows).length)
      end
      updated.each do |change|
        MossUser.where(moss_user_uuid: change.key).update_all(change.values.transform_values(&:last).merge("updated_at" => context.now))
      end
      stats.add("updated", updated.size + apply_person_changes(people))
    end

    private

    # The rows to look up: active or invited, and no row of moss_users has
    # the e-mail.
    def new_emails(rows)
      known = MossUser.where.not(email: [nil, ""]).pluck(Arel.sql("LOWER(email)")).to_set
      rows.select { |row| LOOKUP_STATUSES.include?(row["status"]) }.map { |row| email(row) }
        .reject { |email| email.empty? || known.include?(email) }.to_set
    end

    # The active and invited Moss users of these e-mails; nothing else of
    # the list is kept.
    def lookup(input, emails)
      return {"done" => false} unless input.lookup_possible?

      users = input.client.all("v1/users", params: {sort: "name"}, page_size: 1000)
      {"done" => true, "users" => users.select { |user| LOOKUP_STATUSES.include?(user["status"]) && emails.include?(email(user)) }}
    end

    def email(record) = record["email"].to_s.strip.downcase

    # One row per e-mail: the first; a later row of the same e-mail is left out.
    def unique_rows(rows)
      groups = rows.reject { |row| email(row).empty? }.group_by { |row| email(row) }
      twice = groups.select { |_, same| same.size > 1 }
      collect(:important, "csv_duplicate_email", twice.to_h { |email, same| [email, notice_item(same.first)] })
      collect(:important, "csv_without_email", rows.select { |row| email(row).empty? }.to_h { |row| [row["name"].to_s, notice_item(row)] })
      groups.values.map(&:first)
    end

    def user_change(row, lookup)
      users = existing[email(row)] || []
      return important_for(row, "ambiguous_moss_user") if users.size > 1
      return update(row, users.first) if users.one?

      create(row, lookup)
    end

    def update(row, user)
      wanted = wanted_columns(row, user)
      diff = wanted.filter_map { |column, value| [column, [user[column], value]] unless user[column] == value }.to_h
      return if diff.empty?

      Wsjrdp::Sync::Plan::Change.new(action: "update", key: user.moss_user_uuid, label: row_label(row), values: diff,
        target: "MossUser")
    end

    def create(row, lookup)
      return hint_for(row, "deactivated_not_in_table") unless LOOKUP_STATUSES.include?(row["status"])
      return important_for(row, "not_looked_up") unless lookup["done"]

      found = Array(lookup["users"]).select { |user| email(user) == email(row) }
      return important_for(row, found.empty? ? "no_moss_user" : "several_moss_users") unless found.one?
      return important_for(row, "moss_user_with_other_email") if MossUser.exists?(moss_user_uuid: found.first["id"])

      values = api_columns(found.first).merge(wanted_columns(row, nil))
      Wsjrdp::Sync::Plan::Change.new(action: "create", key: values["moss_user_uuid"], label: row_label(row),
        values: values.as_json, target: "MossUser")
    end

    # The columns the file sets: the phone always, the bank account only
    # when the file has that column.
    def wanted_columns(row, user)
      columns = {"phone" => row["phone"].presence}
      columns["has_bank_account"] = bank_account(row, user) if row.key?("bank_account")
      columns
    end

    def bank_account(row, user)
      return BANK_ACCOUNT[row["bank_account"]] if BANK_ACCOUNT.key?(row["bank_account"])

      important_for(row, "invalid_bank_account", {"moss_bank_account" => row["bank_account"]})
      user&.has_bank_account
    end

    # As the Moss API part writes a user.
    def api_columns(record)
      {"moss_user_uuid" => record["id"], "moss_organisation_uuid" => record["organisationId"],
       "moss_team_uuid" => record["teamId"], "manager_uuid" => record["managerId"], "email" => record["email"],
       "first_name" => record["firstName"], "last_name" => record["lastName"], "status" => record["status"],
       "roles" => Array(record["roles"]).sort, "moss_created_at" => record["createTime"],
       "moss_updated_at" => record["updateTime"], "person_id" => person_by_email(email(record))}
        .merge(MossUser.deleted_placeholder?(record["firstName"], record["email"]) ? {"person_not_needed" => true} : {})
    end

    # moss_phone of the user's person: its person, else the one person whose
    # moss_email is the e-mail.
    def phone_changes(rows, changes)
      created = changes.select { |change| change.action == "create" }.index_by { |change| email(change.values) }
      targets = rows.filter_map do |row|
        user = existing[email(row)]&.then { |users| users.first if users.one? }
        person_id = user&.person_id || created[email(row)]&.values&.dig("person_id") || person_by_email(email(row))
        uuid = user&.moss_user_uuid || created[email(row)]&.key
        [person_id, [row["phone"].presence, uuid]] if person_id && (user || created.key?(email(row)))
      end.to_h
      Person.where(id: targets.keys).pluck(:id, :first_name, :last_name, :additional_info).filter_map do |id, first, last, info|
        phone, uuid = targets[id]
        old = info.to_h["moss_phone"]
        next if old == phone

        person_info_change(id, [first, last], {"moss_phone" => [old, phone]}, uuid)
      end
    end

    def person_by_email(email) = people_by_email[email]&.then { |ids| ids.first if ids.one? }

    def people_by_email
      @people_by_email ||= Person.where("additional_info->>'moss_email' <> ''")
        .pluck(Arel.sql("LOWER(additional_info->>'moss_email')"), :id)
        .group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
    end

    # {lower-case e-mail => [MossUser, …]}
    def existing
      @existing ||= MossUser.where.not(email: [nil, ""]).to_a.group_by { |user| user.email.downcase }
    end

    def row_label(row) = [row["name"].presence, row["email"].presence].compact.uniq.join(" · ")

    # What a notice keeps of a row of the export, without the blank facts.
    def notice_item(row) = {"moss_name" => row["name"], "moss_email" => row["email"], "moss_status" => row["status"]}.compact_blank

    def important_for(row, code, extra = {}) = add_item(:important, code, row, extra)

    def hint_for(row, code) = add_item(:hint, code, row, {})

    def add_item(level, code, row, extra)
      (collected[[level, code]] ||= {})[email(row)] = notice_item(row).merge(extra.compact_blank)
      nil
    end

    def collect(level, code, items) = items.empty? ? nil : (collected[[level, code]] ||= {}).merge!(items)

    def collected = @collected ||= {}

    def notices
      collected.map do |(level, code), items|
        (level == :hint) ? hint(code, items) : important(code, items)
      end
    end
  end
end
