# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Person::StatusController, type: :controller do
  let(:manager) { people(:admin) }
  let(:person) { people(:yp_a_1) }

  before { sign_in(manager) }

  def params = {group_id: person.primary_group_id, id: person.id}

  it "saves the late confirmation ticket into the person log" do
    with_versioning do
      put :update, params: params.merge(person: {late_confirmation_issue: "HELP-42"})
    end

    expect(person.reload.late_confirmation_issue).to eq("HELP-42")
    expect(person.versions.reorder(:id).last.changeset.keys).to include("late_confirmation_issue")
  end

  it "does not save a mandate date sent along" do
    person.update_columns(sepa_mandate_date: Date.new(2025, 6, 1))

    put :update, params: params.merge(person: {sepa_mandate_date: ""})

    expect(person.reload.sepa_mandate_date).to eq(Date.new(2025, 6, 1))
  end

  context "with the page" do
    render_views

    it "offers no field for the mandate date" do
      get :edit, params: params

      expect(response.body).not_to include("person[sepa_mandate_date]")
    end

    it "names the total fee reduction with a link to the fee page" do
      person.update!(wsjrdp_total_fee_reduction: 500, wsjrdp_total_fee_reduction_hint: "Härtefall")

      get :show, params: params

      expect(response.body).to include("Härtefall: reduziert um 500€")
        .and include(person_fee_path(person, anchor: "total_fee_#{person.id}"))
    end

    it "names a planned reduction where none is active" do
      person.update!(planned_total_fee_reduction: 500)

      get :show, params: params

      expect(response.body).to include("Beitragsreduktion").and include("Geplant: reduziert um 500€")
    end

    it "leaves out the total fee reduction where there is none" do
      get :show, params: params

      expect(response.body).not_to include("Beitragsreduktion")
    end
  end
end
