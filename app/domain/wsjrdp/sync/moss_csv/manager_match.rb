# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossCsv
  # The person a manager name of a Moss export names, ignoring case and
  # spaces: the one person with that first and last name, else the one
  # whose first word of the first name and last name give it. Moss shows
  # the everyday first name, Hitobito the full one.
  class ManagerMatch
    # people: [[id, first_name, last_name], …]
    def initialize(people)
      @passes = [->(first) { first }, ->(first) { first.split(" ").first.to_s }].map do |first_name_of|
        people.group_by { |_, first, last| normalize("#{first_name_of.call(normalize(first))} #{last}") }
          .filter_map { |name, same| [name, same.first.first] if same.one? && name.present? }.to_h
      end
    end

    # The person's id, nil when no person or several match.
    def person_id(name)
      name = normalize(name)
      return if name.empty?

      @passes.each { |pass| return pass[name] if pass.key?(name) }
      nil
    end

    private

    def normalize(text) = text.to_s.strip.gsub(/\s+/, " ").downcase
  end
end
