# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A tax sphere (steuerliche Sphäre) of the non-profit. In Moss it is a
# cost carrier.
class WsjrdpSphere < ActiveRecord::Base
  include WsjrdpBudgetable
  include WsjrdpMasterNumber
  include WsjrdpNumberStatus

  # The Moss item that owns the number.
  belongs_to :owner, class_name: "MossDimensionItem", optional: true,
    primary_key: :moss_dimension_item_uuid, foreign_key: :moss_uuid, inverse_of: :sphere

  validates :number, presence: true, uniqueness: true

  def self.booked_numbers = DatevBooking.distinct.pluck(:sphere_number).to_set

  def to_s
    "#{number} #{display_short_name}"
  end
end
