# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027
  # The fields of the form that creates a creditor in Moss, for the standard
  # form builder; Wsjrdp2027::MossSupplierDraft fills and reads them.
  class MossSupplierForm
    include ActiveModel::Model
    include ActiveModel::Attributes

    FIELDS = %w[iban bic ledger_account cost_center team street_and_number zip_code town country].freeze

    FIELDS.each { |field| attribute field, :string }

    def self.model_name = ActiveModel::Name.new(self, nil, "MossSupplier")
  end
end
