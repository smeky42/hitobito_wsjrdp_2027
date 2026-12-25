# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# An item of a Moss dimension (API /v1/dimensions/{id}/items). An item of
# the cost center or cost carrier dimension may own the number of a cost
# center or a sphere.
class MossDimensionItem < ActiveRecord::Base
  include MossSyncedRecord

  STATUS_ACTIVE = "ACTIVE"
  STATUS_DEACTIVATED = "DEACTIVATED"
  STATUS_DELETED = "DELETED"

  validates :moss_dimension_item_uuid, presence: true, uniqueness: true
  validates :moss_dimension_uuid, presence: true

  belongs_to :dimension, class_name: "MossDimension", optional: true,
    primary_key: :moss_dimension_uuid, foreign_key: :moss_dimension_uuid, inverse_of: :items
  belongs_to :manager, class_name: "Person", optional: true,
    foreign_key: :manager_person_id, inverse_of: :managed_cost_center_items

  # The numbers the item owns, by its UUID.
  # rubocop:disable Rails/HasManyOrHasOneDependent -- the number stays when its owner goes
  has_one :cost_center, class_name: "WsjrdpCostCenter",
    primary_key: :moss_dimension_item_uuid, foreign_key: :moss_uuid, inverse_of: :owner
  has_one :sphere, class_name: "WsjrdpSphere",
    primary_key: :moss_dimension_item_uuid, foreign_key: :moss_uuid, inverse_of: :owner
  # rubocop:enable Rails/HasManyOrHasOneDependent

  scope :cost_centers, -> { where(moss_dimension_uuid: MossDimension::COST_CENTER_UUID) }
  scope :cost_carriers, -> { where(moss_dimension_uuid: MossDimension::COST_CARRIER_UUID) }
  scope :other_dimensions, -> { where.not(moss_dimension_uuid: MossDimension::FIXED_UUIDS) }

  def to_s = [code, name].compact_blank.join(" ").presence || moss_dimension_item_uuid
end
