# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A movement of the Moss wallet: a card payment, a payout or a top-up. The
# amount contains the fees, so the sum of all movements is the balance.
class MossBankTransaction < ActiveRecord::Base
  include MossSyncedRecord

  belongs_to :fin_account, class_name: "WsjrdpFinAccount", optional: true, inverse_of: :moss_bank_transactions
  belongs_to :moss_transaction, optional: true, inverse_of: :bank_transactions

  has_many :fees, class_name: "MossFee", inverse_of: :moss_bank_transaction, dependent: :restrict_with_error

  validates :moss_bank_transaction_uuid, presence: true, uniqueness: true
  validates :bank_transaction_type, :booking_date, :signed_base_amount, presence: true

  def signed_base_amount_without_fees = signed_base_amount - fees_base_amount
end
