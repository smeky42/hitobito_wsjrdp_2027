# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# Who may see and edit a person's deregistration page. Unit leaders, youth
# participants and IST members are refused in their own ability specs.
describe PersonAbility do
  before_all(setup_fixtures: true) {}

  let_it_be(:accountant) do
    extern = Group::Extern.create!(name: "Extern", parent: groups(:root))
    Fabricate(Group::Extern::FinanceAccountant.name.to_sym, group: extern).person
  end

  def may?(user, other) = %i[show_deregistration update_deregistration].map { |action| Ability.new(user).can?(action, other) }

  it "grants both to the CMT and to a MIST in their own layer, to nobody else" do
    aggregate_failures do
      expect(may?(people(:cmt_leader), people(:yp_a_1))).to eq([true, true])
      expect(may?(people(:mist_a_1), people(:ist_a_1))).to eq([true, true])
      expect(may?(people(:mist_a_1), people(:ist_b_1))).to eq([false, false])
      expect(may?(accountant, people(:yp_a_1))).to eq([false, false])
    end
  end
end
