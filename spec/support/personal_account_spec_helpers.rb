# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module PersonalAccountSpecHelpers
  # A saved personal account whose number an ACTIVE Moss supplier with the
  # given values owns.
  def owned_personal_account(number, supplier: {}, **attrs)
    owner = MossSupplier.create!(moss_supplier_uuid: SecureRandom.uuid, code: number, moss_status: "ACTIVE", **supplier)
    WsjrdpPersonalAccount.create!(number: number, moss_uuid: owner.moss_supplier_uuid, **attrs)
  end
end

RSpec.configure { |config| config.include PersonalAccountSpecHelpers }
