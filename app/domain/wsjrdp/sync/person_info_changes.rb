# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync
  # Changes to keys of people.additional_info, as a part plans and writes
  # them: one change per person, keyed "person:<id>", ref the record the
  # values come from.
  module PersonInfoChanges
    PERSON_KEY = "person:"

    private

    # names: [first name, last name]; values: {key => [old, new]}
    def person_info_change(id, names, values, ref)
      Plan::Change.new(action: "update", key: "#{PERSON_KEY}#{id}", label: names.compact_blank.join(" ").presence || "##{id}",
        values: values, target: "Person", target_column: "additional_info", ref: ref)
    end

    def person_change?(change) = change.key.to_s.start_with?(PERSON_KEY)

    # One statement for all people, one insert for their versions.
    def apply_person_changes(changes)
      return 0 if changes.empty?

      rows = changes.map do |change|
        id = Integer(change.key.delete_prefix(PERSON_KEY))
        set = change.values.transform_values(&:last).compact
        [id, set, change.values.keys - set.keys, change.values]
      end
      values = rows.map { |id, set, unset, _| "(#{id}, #{quote(set.to_json)}::jsonb, #{quote_array(unset)})" }
      written = Person.connection.update(<<~SQL.squish)
        UPDATE people SET additional_info = (COALESCE(people.additional_info, '{}') - v.unset) || v.set, updated_at = #{quote(context.now)}
        FROM (VALUES #{values.join(", ")}) AS v(id, set, unset) WHERE people.id = v.id
      SQL
      PaperTrail::Version.insert_all!(rows.map { |id, _, _, values| version(id, values) })
      written
    end

    def version(id, values)
      {item_type: "Person", item_id: id, main_type: "Person", main_id: id, event: "update",
       whodunnit: context.actor&.id&.to_s, whodunnit_type: "Person", created_at: context.now,
       object_changes: YAML.dump(values)}
    end

    def quote(value) = Person.connection.quote(value)

    def quote_array(values) = "ARRAY[#{values.map { |value| quote(value) }.join(", ")}]::text[]"
  end
end
