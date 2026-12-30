# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Person do
  let(:person) { people(:yp_a_1) }
  let(:ul) { people(:ul_a_1) }
  let(:yp) { people(:yp_a_2) }
  let(:ist) { people(:ist_a_1) }

  before { [ul, yp, ist].each { |buddy| buddy.update_columns(buddy_id: "Anis-Dill") } }

  {buddy_id_ul: :ul, buddy_id_yp: :yp}.each do |field, buddy|
    describe field.to_s do
      let(:valid_id) { "Anis-Dill-#{send(buddy).id}" }
      let(:invalid_id) { "Anis-Dill-#{ist.id}" }

      it "accepts a buddy with the right role" do
        person.update!(field => valid_id)

        expect(person.reload[field]).to eq(valid_id)
      end

      it "refuses a new buddy with another role" do
        person[field] = invalid_id

        expect(person).not_to be_valid
        expect(person.errors.attribute_names).to eq([field])
      end

      it "does not check a stored buddy when another field changes" do
        person.update_columns(field => invalid_id)

        person.update!(first_name: "Kim")

        expect(person.reload).to have_attributes(:first_name => "Kim", field => invalid_id)
      end
    end
  end
end
