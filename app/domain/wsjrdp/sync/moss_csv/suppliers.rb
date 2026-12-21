# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossCsv
  # The supplier list (suppliers.csv) into moss_suppliers. Type and account
  # holder come only from this file; its columns without a field go to
  # other_moss_columns. The file's references to other records are left out:
  # the API part keeps them as UUIDs.
  class Suppliers < MasterRecords
    self.key = "moss_csv.suppliers"
    self.csv_kind = :moss_suppliers
    self.api_part_class = Wsjrdp::Sync::MossApi::Suppliers
    self.own_columns = {"account_holder_name" => "account_holder_name", "type" => "supplier_type"}.freeze
    self.shared_columns = {"name" => "name", "vat_id" => "vat_id", "iban" => "iban", "bic" => "bic",
                           "currency" => "currency", "payment_method" => "default_payment_method",
                           "street" => "street", "address_second_line" => "address_second_line",
                           "post_code" => "post_code", "city" => "city", "country" => "country"}.freeze

    def applied = api_part_class.new(context).applied
  end
end
