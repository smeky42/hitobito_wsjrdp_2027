# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The names Sachkonten and Kreditoren go by -- name, short name and aliases --
# so that a new alias can be checked against all of them. Two names are the
# same regardless of case and of repeated spaces.
module Fin::AccountNames
  FIELDS = %i[name short_name aliases].freeze

  module_function

  def key(text) = text.to_s.squish.downcase.presence

  # key => ["Sachkonto 41030 (Name)", ...] over every account, without the
  # aliases of `except` -- the very aliases being checked.
  def index(except: nil)
    models.each_with_object(Hash.new { |hash, k| hash[k] = [] }) do |model, index|
      model.pluck(:id, :number, *FIELDS).each do |id, number, name, short_name, aliases|
        own = except.is_a?(model) && except.id == id
        names = {name: [name], short_name: [short_name], aliases: (own ? [] : aliases)}
        names.each do |field, texts|
          texts.filter_map { |text| key(text) }.uniq.each do |k|
            index[k] << "#{model.model_name.human} #{number} (#{model.human_attribute_name(field)})"
          end
        end
      end
    end
  end

  # alias => the other places it is used, for the aliases of `record` that clash.
  def clashes(record)
    return {} if record.aliases.blank?

    names = index(except: record)
    record.aliases.filter_map { |text| [text, names[key(text)]] if names.key?(key(text)) }.to_h
  end

  def models = [WsjrdpLedgerAccount, WsjrdpPersonalAccount]
end
