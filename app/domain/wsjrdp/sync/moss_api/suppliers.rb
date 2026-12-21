# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
module Wsjrdp::Sync::MossApi
  # The suppliers (GET /v1/suppliers) into moss_suppliers; they own the
  # creditor numbers of wsjrdp_personal_accounts. Account holder and type
  # come from the CSV export.
  class Suppliers < MasterPart
    self.key = "moss_api.master_data.suppliers"
    self.path = "v1/suppliers"
    self.model = MossSupplier
    self.uuid_column = "moss_supplier_uuid"
    self.number_model = WsjrdpPersonalAccount
    self.new_number_values = {"account_kind" => "CREDITOR"}.freeze
    self.sort_orders = %w[supplier_number -supplier_number].freeze

    # The columns one supplier fills, as a run writes them; also for a
    # supplier read outside a run.
    def supplier_attributes(record) = attributes(record)

    # A supplier created from a person's page that the committed rows hold
    # is linked to the person. One that fails stays open for the next try.
    def applied
      Wsjrdp2027::MossWriteRecord.open(Wsjrdp2027::MossSupplierCreation::ACTION).each do |record|
        Wsjrdp2027::MossSupplierCompletion.new(record, actor: context.actor, by: "sync", read: false).call
      rescue => e
        Rails.logger.error("completing #{record.name} after the supplier sync failed: #{e.class}: #{e.message}")
      end
    end

    private

    def more_attributes(record)
      address = record["address"] || {}
      {currency: text(record["currency"]), vat_id: text(record["vatIdNo"]),
       default_payment_method: text(record["defaultPaymentMethod"]), iban: text(record["iban"]), bic: text(record["bic"]),
       account_number: text(record["accountNumber"]), sort_code: text(record["sortCode"]),
       street: text(address["streetAddress"]), address_second_line: text(address["addressLine2"]),
       post_code: text(address["postCode"]), city: text(address["city"]), country: text(address["country"]),
       default_team_uuid: record["defaultTeamId"], default_expense_account_uuid: record["defaultExpenseAccountId"],
       default_cost_center_uuid: record["defaultCostCenterId"], default_cost_carrier_uuid: record["defaultCostCarrierId"],
       default_payment_term_uuid: record["paymentTermId"], default_vat_rate_uuid: record["defaultVatRateId"]}
    end
  end
end
