# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The Status page only shows the deregistration; it is edited on the
# deregistration page.
describe Person::StatusController do
  let(:admin) { people(:admin) }
  let(:yp) { people(:yp_a_1) }

  before { sign_in(admin) }

  def params = {group_id: yp.primary_group_id, id: yp.id}

  it "does not save deregistration fields" do
    put :update, params: params.merge(person: {deregistration_issue: "Ticket 1",
                                               deregistration_effective_date: "2026-12-31"})

    expect(yp.reload).to have_attributes(deregistration_issue: nil, deregistration_effective_date: nil)
  end

  context "with the page" do
    render_views

    before { yp.update!(deregistration_issue: "Ticket 7") }

    it "links to the deregistration page" do
      get :show, params: params

      expect(response.body).to include(person_deregistration_path(yp)).and include("Ticket 7")
    end

    it "shows nothing of the deregistration without show_deregistration" do
      ability = Ability.new(admin)
      ability.cannot(:show_deregistration, Person)
      allow(controller).to receive(:current_ability).and_return(ability)

      get :show, params: params

      expect(response.body).not_to include(person_deregistration_path(yp))
      expect(response.body).not_to include("Ticket 7")
    end
  end
end
