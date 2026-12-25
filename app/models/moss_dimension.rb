# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A dimension in Moss (API /v1/dimensions) with its items.
class MossDimension < ActiveRecord::Base
  include MossSyncedRecord

  # Fixed by Moss for every organisation.
  COST_CENTER_UUID = "00000000-0000-0000-0000-000000000001"
  COST_CARRIER_UUID = "00000000-0000-0000-0000-000000000002"
  FIXED_UUIDS = [COST_CENTER_UUID, COST_CARRIER_UUID].freeze

  STATUS_ACTIVE = "ACTIVE"
  STATUS_DELETED = "DELETED"

  # The models whose numbers the items of a dimension may own.
  NUMBER_MODELS = %w[WsjrdpCostCenter WsjrdpSphere].freeze

  validates :moss_dimension_uuid, presence: true, uniqueness: true
  validates :number_model, inclusion: {in: NUMBER_MODELS}, uniqueness: true, allow_nil: true

  normalizes :name_override, with: ->(name) { name.strip.presence }

  alias_attribute :status, :moss_status

  # rubocop:disable Rails/HasManyOrHasOneDependent -- references may dangle
  has_many :items, class_name: "MossDimensionItem",
    primary_key: :moss_dimension_uuid, foreign_key: :moss_dimension_uuid, inverse_of: :dimension
  # rubocop:enable Rails/HasManyOrHasOneDependent

  scope :active, -> { where(moss_status: STATUS_ACTIVE) }

  def self.for_number_model(model) = find_by(number_model: model.name)

  def number_model_class = (number_model.constantize if NUMBER_MODELS.include?(number_model))

  def to_s = effective_name.presence || moss_dimension_uuid
end
