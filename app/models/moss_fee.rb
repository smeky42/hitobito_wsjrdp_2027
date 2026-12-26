# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A fee of a card payment or a payout. It is no booking. A card payment contains
# its fee; the fees of a payout come on top of the Moss transaction.
class MossFee < ActiveRecord::Base
  include MossSyncedRecord

  belongs_to :moss_transaction, optional: true, inverse_of: :fees
  belongs_to :moss_bank_transaction, optional: true, inverse_of: :fees

  validates :fee_type, :signed_base_amount, presence: true
  validates :included_in_transaction, inclusion: {in: [true, false]}
  validates :moss_bank_fee_uuid, :moss_line_uuid, uniqueness: true, allow_nil: true
  validate :owner_present
  validate :owners_match

  scope :on_top, -> { where(included_in_transaction: false) }

  private

  def owner_present
    errors.add(:base, :invalid) if moss_transaction.nil? && moss_bank_transaction.nil?
  end

  def owners_match
    return if moss_bank_transaction.nil? || moss_bank_transaction.moss_transaction_id == moss_transaction_id

    errors.add(:moss_transaction, :invalid)
  end
end
