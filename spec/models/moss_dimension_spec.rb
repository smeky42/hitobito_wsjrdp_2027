# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe MossDimension do
  def dimension(number_model) = described_class.new(moss_dimension_uuid: SecureRandom.uuid, number_model: number_model)

  it "finds the dimension of a number model, and allows each listed model once" do
    cost_centers = dimension("WsjrdpCostCenter").tap(&:save!)

    aggregate_failures do
      expect(described_class.for_number_model(WsjrdpCostCenter)).to eq(cost_centers)
      expect(cost_centers.number_model_class).to eq(WsjrdpCostCenter)
      expect(dimension("WsjrdpCostCenter")).not_to be_valid
      expect(dimension("Person")).not_to be_valid
      expect(dimension(nil)).to be_valid
    end
  end

  it "takes the name in Hitobito unless it is blank" do
    named = ->(override) do
      dimension(nil).tap { |d| d.update!(name: "Moss", name_override: override) }.reload
    end

    expect([nil, "", "  ", " Treffen "].map { |override| named.call(override).effective_name })
      .to eq(%w[Moss Moss Moss Treffen])
  end

  it "ignores a blank name in Hitobito that was written past the model" do
    written = dimension(nil).tap { |d| d.update!(name: "Moss") }
    described_class.where(id: written.id).update_all("name_override = '  '")

    expect(written.reload.to_s).to eq("Moss")
  end
end
