# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Person do
  it "names the contract with its date and as stored" do
    person = Person.new(contract_status: "confirmed", contract_confirmed_at: Time.zone.local(2025, 10, 12, 9))

    expect(person.contract_status_display).to eq("#{Settings.contract_status.confirmed} seit 12.10.2025 (confirmed)")
  end
end
