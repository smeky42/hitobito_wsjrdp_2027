# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe MossBooking do
  describe "dimension_items" do
    let(:dimension) { "d0000000-0000-0000-0000-000000000001" }
    let(:item) { "a0000000-0000-0000-0000-000000000001" }

    def errors_for(value)
      described_class.new(dimension_items: value).tap(&:validate).errors[:dimension_items]
    end

    it "is empty by default" do
      expect(described_class.new.dimension_items).to eq({})
      expect(errors_for({})).to be_empty
    end

    it "accepts one item for each dimension" do
      expect(errors_for({dimension => item})).to be_empty
    end

    it "rejects values that are not UUIDs" do
      [{dimension => "V1"}, {dimension => ""}, {dimension => nil}, {"event" => item}, [item], nil].each do |value|
        expect(errors_for(value)).to be_present, value.inspect
      end
    end
  end
end
