# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A receipt in Moss: its name, size and owners. The content stays in Moss.
class MossFile < ActiveRecord::Base
  include MossSyncedRecord

  has_many :links, class_name: "MossFileLink", inverse_of: :moss_file, dependent: :destroy
  has_many :moss_transactions, -> { distinct }, through: :links

  validates :moss_file_uuid, presence: true, uniqueness: true

  def to_s = original_name.presence || name.presence || moss_file_uuid
end
