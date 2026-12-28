# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe PeopleController, type: :controller do
  render_views

  let(:person) { people(:yp_a_1) }

  before { sign_in(people(:admin)) }

  %w[rdp_association rdp_association_region rdp_association_sub_region rdp_association_group].each do |attr|
    it "writes #{attr} as a string into the script of the form" do
      person.update_columns(attr => "';alert(1);'</script>")

      get :edit, params: {group_id: person.primary_group_id, id: person.id}

      expect(response.body).to include("var #{attr} = \"';alert(1);'\\u003c/script\\u003e\";")
    end
  end

  context "with an association tree" do
    let(:tree_line) { "var association_tree = {\"Jeanne d'Arc \\u0026 Afra\":{}};" }

    before do
      allow(YAML).to receive(:load_file).and_call_original
      allow(YAML).to receive(:load_file).with(HitobitoWsjrdp2027::Wagon.root.join("config/rdp_groups.yml"))
        .and_return("test" => {"Jeanne d'Arc & Afra" => {}})
    end

    it "writes names with ' and & into the script" do
      get :edit, params: {group_id: person.primary_group_id, id: person.id}

      expect(response.body).to include(tree_line)
    end

    it "has the tree in the form after an invalid input too" do
      put :update, params: {group_id: person.primary_group_id, id: person.id, person: {email: "invalid"}}

      expect(response).to have_http_status(422)
      expect(response.body).to include(tree_line)
    end
  end
end
