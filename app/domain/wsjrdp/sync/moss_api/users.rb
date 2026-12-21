# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync::MossApi
  # The users (GET /v1/users) into moss_users. An empty person is filled
  # with the one person whose moss_email is the user's e-mail (ignoring
  # case); a person set in Hitobito stays. The person with that moss_email
  # gets moss_status, moss_team and moss_roles, with a PaperTrail version.
  # The phone comes from the CSV export only.
  class Users < ListPart
    include Wsjrdp::Sync::PersonInfoChanges
    self.key = "moss_api.organisation_structure.users"
    self.depends_on = [Teams.key]
    self.path = "v1/users"
    self.model = MossUser
    self.extra_statuses = (MossUser::STATUSES - [MossUser::STATUS_ACTIVE]).freeze
    self.uuid_column = "moss_user_uuid"
    self.notice_fields = {"unknown_team" => "moss_team_uuid", "unknown_manager" => "manager_uuid",
                          "without_person" => "person_id", "without_person_deactivated" => "person_id",
                          "ambiguous_person" => "person_id", "moss_user_without_contract" => "person_id",
                          "moss_user_contract_ended" => "person_id"}.freeze
    # A person without a contract has no Moss user as a rule, nor has one who
    # left without a contract running: for them, no user is no news.
    NO_USER_EXPECTED = ->(status, contract) { contract == "none" || (status == "deregistered" && contract == "ended") }

    def apply(data, plan) = super.add("updated", mark_deleted_users_person_not_needed(records(data)))

    private

    def side_changes(records, _table, _moss_changes) = person_changes(records)

    def apply_side_changes(changes) = Wsjrdp::Sync::Stats.new.add("updated", apply_person_changes(changes))

    def mark_deleted_users_person_not_needed(records)
      deleted = records.select { |record| MossUser.deleted_placeholder?(record["firstName"], record["email"]) }
      return 0 if deleted.empty?

      MossUser.where(moss_user_uuid: deleted.pluck("id"), person_not_needed: false)
        .update_all(person_not_needed: true, updated_at: context.now)
    end

    def attributes(record)
      {moss_user_uuid: record["id"], moss_organisation_uuid: record["organisationId"],
       moss_team_uuid: record["teamId"], manager_uuid: record["managerId"], email: record["email"],
       first_name: record["firstName"], last_name: record["lastName"], moss_status: record["status"],
       roles: roles(record), moss_created_at: instant(record["createTime"]),
       moss_updated_at: instant(record["updateTime"]), person_id: person_id(record)}
    end

    def label(record)
      [record["first_name"], record["last_name"]].compact_blank.join(" ").presence || record["email"].presence ||
        record["moss_user_uuid"]
    end

    def notice_item(record)
      {"moss_first_name" => text(record["firstName"]), "moss_last_name" => text(record["lastName"]),
       "moss_email" => record["email"], "moss_status" => record["status"]}.compact_blank
    end

    # What a notice keeps of a person, enough to name it when it is gone.
    def person_facts(person)
      {"person_id" => person.id, "person_name" => person.full_name, "wsjrdp_role" => person.wsjrdp_role}.compact_blank
    end

    # Sorted: Moss's order carries no meaning and may change.
    def roles(record) = Array(record["roles"]).sort

    def person_id(record) = current_people[record["id"].to_s.downcase] || match(record)

    # The one person with the user's Moss e-mail, or nil.
    def match(record) = matches(record).then { |matches| matches.first if matches.one? }

    def matches(record) = people_by_email[record["email"].to_s.downcase] || []

    # {lower-case Moss e-mail => [person id, …]}
    def people_by_email
      @people_by_email ||= Person.where("additional_info->>'moss_email' <> ''")
        .pluck(Arel.sql("LOWER(additional_info->>'moss_email')"), :id)
        .group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
    end

    def current_people = @current_people ||= MossUser.pluck(:moss_user_uuid, :person_id).to_h

    # One change per person whose fields differ; values {field => [old, new]},
    # ref the Moss user they come from.
    def person_changes(records)
      targets = records.filter_map { |record| (id = match(record)) && [id, [person_fields(record), record["id"]]] }.to_h
      people = Person.where(id: targets.keys).pluck(:id, :first_name, :last_name, :additional_info)
      people.filter_map do |id, first_name, last_name, info|
        fields, uuid = targets[id]
        diff = fields.filter_map { |field, value| [field, [info[field], value]] unless same?(info[field], value) }.to_h
        next if diff.empty?

        person_info_change(id, [first_name, last_name], diff, uuid)
      end
    end

    # Roles in another order are the same roles.
    def same?(old, new) = (old.is_a?(Array) && new.is_a?(Array)) ? old.sort == new : old == new

    def person_fields(record)
      {"moss_status" => record["status"].presence, "moss_team" => team_names[record["teamId"]],
       "moss_roles" => roles(record).presence}
    end

    def notices(records, changes, table)
      teams = known(MossTeam, :moss_team_uuid, Teams.key, Teams.data_name)
      managers = Set.new(records.pluck("id"))
      without_person = records.select { |record| person_id(record).nil? }
      needing_person = without_person.reject { |record| person_not_needed?(record) }
      ambiguous = needing_person.select { |record| matches(record).size > 1 }
      deactivated, active = needing_person.partition { |record| record["status"] == MossUser::STATUS_DEACTIVATED }
      (super + [warning("ambiguous_person", ambiguous_items(ambiguous)),
        important("unknown_team", dangling(records, "teamId", teams)),
        important("unknown_manager", dangling(records, "managerId", managers)),
        important("without_person", items(active)),
        hint("without_person_deactivated", items(deactivated)),
        important("moss_user_without_contract", users_without_contract(records)),
        warning("moss_user_contract_ended", users_contract_ended(records))] +
        people_without_user_notices(records)).reject { |notice| notice.keys.empty? }
    end

    def ambiguous_items(records)
      people = Person.where(id: records.flat_map { |record| matches(record) }).index_by(&:id)
      records.to_h do |record|
        [record["id"], notice_item(record).merge("people" => matches(record).filter_map { |id| people[id] && person_facts(people[id]) })]
      end
    end

    def person_not_needed?(record)
      MossUser.deleted_placeholder?(record["firstName"], record["email"]) ||
        marked_person_not_needed.include?(record["id"].to_s.downcase)
    end

    # Lower-case UUIDs of the users already marked as needing no person.
    def marked_person_not_needed
      @marked_person_not_needed ||= MossUser.where(person_not_needed: true).pluck(:moss_user_uuid)
        .to_set { |uuid| uuid.to_s.downcase }
    end

    # Users whose person has no contract and is not marked to use Moss without one.
    def users_without_contract(records)
      users_of_people(records, without_mark(Person.where(contract_status: "none"), "moss_access_without_contract"))
    end

    # A mark counts when its value is true, as boolean or as text.
    def without_mark(scope, key) = scope.where("(people.additional_info->>?) IS DISTINCT FROM 'true'", key)

    # Users with access to Moss whose person's contract ended.
    def users_contract_ended(records)
      with_access = records.reject { |record| record["status"] == MossUser::STATUS_DEACTIVATED }
      users_of_people(with_access, Person.where(contract_status: "ended"))
    end

    # The records linked to a person in scope, each with its person.
    def users_of_people(records, scope)
      linked = records.filter_map { |record| (id = person_id(record)) && [record, id] }
      people = scope.where(id: linked.map(&:last)).index_by(&:id)
      linked.select { |_, id| people.key?(id) }.to_h { |record, id| [record["id"], notice_item(record).merge(person_facts(people[id]))] }
    end

    # People whose Moss e-mail is no user's: important, unless no user is
    # what to expect of them (NO_USER_EXPECTED), then a hint. Each also says
    # whether a user of the same name exists, in case the e-mail is wrong.
    def people_without_user_notices(records)
      emails = records.to_set { |record| record["email"].to_s.downcase }
      ids = people_by_email.except(*emails).values.flatten
      people = without_mark(Person.where(id: ids), "moss_user_not_needed").order(:last_name, :first_name).to_a
      expected, other = people.partition { |person| NO_USER_EXPECTED.call(person.status, person.contract_status) }
      by_name = records.group_by { |record| name_key(record["firstName"], record["lastName"]) }
      [important("person_without_moss_user", person_items(other, by_name)),
        hint("person_without_moss_user_expected", person_items(expected, by_name))]
    end

    # {"person:<id>" => the person, its status and contract, its Moss e-mail and
    # the Moss users of the same name, in case the e-mail is wrong}
    def person_items(people, by_name)
      people.to_h do |person|
        same_name = Array(by_name[name_key(person.first_name, person.last_name)])
          .map { |user| {"moss_user_uuid" => user["id"]}.merge(notice_item(user)) }
        ["#{PERSON_KEY}#{person.id}", person_facts(person).merge("person_status" => person.status,
          "contract_status" => person.contract_status, "person_moss_email" => person.moss_email,
          "same_name_moss_users" => same_name).compact]
      end
    end

    def name_key(first_name, last_name) = [first_name, last_name].map { |part| part.to_s.squish.downcase }
  end
end
