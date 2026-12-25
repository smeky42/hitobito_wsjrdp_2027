# frozen_string_literal: true

# Shared ability constraints for the finance tiers.
#
# The tiers are CUMULATIVE: whoever may edit may also read, whoever
# may administer may do both.
#
# :finance_audit sits between read and edit and is still READ-ONLY.
#
# Deliberately NOT bound to the root layer. Two legitimate role
# placements would otherwise be locked out:
#   * Group::Extern::FinanceAuditor holds :finance_read on the EXTERN
#     layer,
#   * a Group::Root::Finance role in a NESTED Group::Root holds
#     :finance on that nested layer, not on the root one.
# Holding the permission at all is therefore the criterion. That is
# safe because every role granting a finance tier sets
# admin_only_assignment, so only CMT admins can hand them out in the
# first place.
module Wsjrdp2027::FinanceAccess
  # The real permissions, ascending. Nobody ever holds the not-listed
  # :finance_none. It is the symbol for holding none of the real
  # permissions, so that "no finance rights at all" can be named,
  # compared and chosen as a cap like any other tier
  # (Wsjrdp2027::FinanceCap).
  FINANCE_TIERS = %i[finance_read finance_audit finance finance_manage].freeze
  WRITING_TIERS = %i[finance finance_manage].freeze

  # The finance models that share the whole ladder, from the read tier up.
  def self.ladder_models
    [WsjrdpCamtTransaction, WsjrdpPaymentPlan, WsjrdpFinAccount, MossTransaction, MossExpense,
      MossBooking, MossDimension, DatevBooking, DatevBookingBatch, WsjrdpLedgerAccount, WsjrdpCostCenter,
      WsjrdpPersonalAccount]
  end

  # The Moss users, teams and departments: personal data, so from the audit
  # tier up, like the person-level models.
  def self.moss_organisation_models = [MossUser, MossTeam, MossDepartment]

  # The finance models with person-level data, from the audit tier up.
  def self.person_level_models = [AccountingEntry, WsjrdpDirectDebitPreNotification, *moss_organisation_models]

  # What the write and the manage tier may do with an Umbuchung
  # (WsjrdpInternalTransfer): the same, everything.
  INTERNAL_TRANSFER_ACTIONS = %i[show log create update destroy].freeze

  def if_finance_read
    finance_tiers.any?
  end

  def if_finance_audit
    finance_tiers.include?(:finance_audit)
  end

  def if_finance_write
    finance_tiers.any? { |tier| WRITING_TIERS.include?(tier) }
  end

  # The action this tier guards is :admin_finance, on the finance models as
  # on a person.
  def if_finance_manage
    finance_tiers.include?(:finance_manage)
  end

  private

  def finance_tiers
    user_context.all_permissions & FINANCE_TIERS
  end
end
