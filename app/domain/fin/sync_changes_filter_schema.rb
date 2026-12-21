# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The changes of a master-data part of a sync run, filtered by Moss status;
# the quick filter "ohne DELETED" is pressed by default.
module Fin::SyncChangesFilterSchema
  extend Wsjrdp::Filtering::ArrayFilterSchema

  MASTER_MODELS = %w[MossDimensionItem MossExpenseAccount MossSupplier].freeze
  NOT_DELETED = [[["moss_status", "not_in", Wsjrdp::Sync::NumberLinks::DELETED]]].freeze

  SOURCE = Wsjrdp::Filtering::ArraySource.define(:sync_changes) do |s|
    s.field :moss_status, :text, ->(row) { row.moss_status.to_s }
  end

  STATUS_OPTIONS = Wsjrdp::Filtering::Options.values(-> {
    (Wsjrdp::Sync::NumberLinks::TIERS + [""]).map { |status| [status, status.presence || "–"] }
  })

  SCHEMA = Wsjrdp::Filtering::Schema.define do |s|
    s.attribute key: :moss_status, short_key: :ms, label: "Moss-Status",
      type: Wsjrdp::Filtering::Types::ENUM, operators: %i[in not_in], column: :moss_status, options: STATUS_OPTIONS
  end

  MASTER_FILTER = {schema: self, default: NOT_DELETED,
                   presets: [{key: "not_deleted", label: "ohne DELETED", slots: NOT_DELETED}]}.freeze

  # A part that writes a Moss master table and links its numbers.
  def self.master_part?(part_class) = MASTER_MODELS.include?(part_class.try(:model)&.name)

  def self.bound(except: nil) = SCHEMA.bind(SOURCE, except: except)

  def self.array_strategy = :ruby
end
