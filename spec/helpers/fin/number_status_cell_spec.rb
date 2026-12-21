# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027
require "spec_helper"

# The status cell of the master-data lists.
describe Fin::BookkeepingHelper do
  def cell(status) = Nokogiri::HTML.fragment(helper.fin_number_status_cell(status)).at_css("span.number-status")

  it "shows the tinted icon of each status with its word as tooltip" do
    aggregate_failures do
      expect([cell("active")["class"], cell("active")["title"]]).to eq(["number-status number-status-active", "Aktiv"])
      expect(cell("active").at_css("i")["class"]).to eq("fas fa-circle")
      expect(cell("deactivated").at_css("i")["class"]).to eq("fas fa-adjust")
      expect(cell("deleted").at_css("i")["class"]).to eq("far fa-circle")
    end
  end
end
