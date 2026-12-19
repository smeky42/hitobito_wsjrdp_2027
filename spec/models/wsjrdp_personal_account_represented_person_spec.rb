# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe WsjrdpPersonalAccount do
  let(:account) { described_class.create!(number: "700001", name: "TN 1") }

  it "links a person only while none is linked" do
    described_class.where(id: account.id).update_all(represented_person_id: people(:yp_a_2).id)

    expect(account.link_represented_person!(people(:yp_a_1).id, {})).to be(false)
    expect(account.represented_person_id).to eq(people(:yp_a_2).id)
  end

  it "unlinks only the person that is linked" do
    described_class.where(id: account.id).update_all(represented_person_id: people(:yp_a_2).id)

    expect(account.unlink_represented_person!(people(:yp_a_1).id)).to be(false)
    expect(account.represented_person_id).to eq(people(:yp_a_2).id)
  end

  it "stands for the linked person, or for the one it is named after while nobody is linked" do
    person = Person.new(id: 7)
    aggregate_failures do
      expect(described_class.new(name: "TN 7")).to be_stands_for(person)
      expect(described_class.new(name: "TN 8", represented_person_id: 7)).to be_stands_for(person)
      expect(described_class.new(name: "TN 7", represented_person_id: 8)).not_to be_stands_for(person)
    end
  end
end
