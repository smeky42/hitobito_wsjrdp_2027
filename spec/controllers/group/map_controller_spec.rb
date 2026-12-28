# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Group::MapController do
  render_views

  let(:group) { groups(:unit_a) }
  let(:person) { people(:yp_a_1) }

  def show_map_with(attrs)
    person.update_columns(status: "confirmed", latitude: 50.1, longitude: 8.6, **attrs)
    get :index, params: {group_id: group.id}
    expect(response).to be_successful
  end

  def person_on_map
    JSON.parse(assigns(:people_json)).find { |p| p["id"] == person.id }
  end

  before { sign_in(people(:ul_a_1)) }

  it "colors a person by the unit code" do
    show_map_with(unit_code: "8a9a5b")

    expect(person_on_map).to include("unit_code" => "#8A9A5B", "unit_color" => "#8A9A5B")
    expect(response.body).to include("background-color: #8A9A5B;")
  end

  it "shows a person without a unit code in gray" do
    show_map_with(unit_code: nil, cluster_code: nil)

    expect(person_on_map).to include("unit_code" => nil, "unit_color" => "#666666")
  end

  it "keeps an invalid unit code as a filter, but shows it in gray" do
    show_map_with(unit_code: "red;x:<b>")

    expect(person_on_map).to include("unit_code" => "red;x:<b>", "unit_color" => "#666666")
    expect(response.body).to include("background-color: #666666;")
    expect(response.body).not_to include("background-color: red")
  end

  it "does not let a value end the script" do
    show_map_with(rdp_association_group: "</script><img src=x>")

    expect(person_on_map["rdp_association_group"]).to eq("</script><img src=x>")
    expect(response.body).not_to include("<img src=x>")
  end
end
