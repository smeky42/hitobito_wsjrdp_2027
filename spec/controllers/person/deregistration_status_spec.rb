# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The two rights of the deregistration page, and the status it may set.
describe Person::DeregistrationController do
  let(:admin) { people(:admin) }
  let(:yp) { people(:yp_a_1) }

  def update(**extra) = put(:update, params: {person_id: yp.id, person: {deregistration_issue: "Ticket 1"}, **extra})

  context "with show_deregistration alone" do
    before do
      sign_in(admin)
      ability = Ability.new(admin)
      ability.cannot(:update_deregistration, Person)
      allow(controller).to receive(:current_ability).and_return(ability)
    end

    it "shows the page" do
      get :show, params: {person_id: yp.id}

      expect(response).to be_successful
    end

    it "refuses a save" do
      expect { update }.to raise_error(CanCan::AccessDenied)
    end
  end

  context "as an admin" do
    before { sign_in(admin) }

    it "notes the deregistration of an active person and names it in the flash" do
      yp.update_columns(status: "confirmed")

      update(note_status: "1")

      expect(yp.reload.status).to eq("deregistration_noted")
      expect(flash[:notice]).to include("#{Person.human_attribute_name(:status)}: #{Settings.status.confirmed} → #{Settings.status.deregistration_noted}")
    end

    it "leaves a deregistered person's status alone" do
      yp.update_columns(status: "deregistered")

      update(note_status: "1")

      expect(yp.reload.status).to eq("deregistered")
    end

    context "with the page" do
      render_views

      it "hints at an active status once a compensation is entered" do
        yp.update_columns(status: "confirmed")
        yp.update!(deregistration_actual_compensation_cents: 5_000)

        get :show, params: {person_id: yp.id}

        expect(response.body).to include("dereg-status-hint")
      end
    end
  end
end
