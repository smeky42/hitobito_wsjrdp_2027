# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Fin::MossDepartmentsHelper do
  it "explains only a status Hitobito set" do
    deleted = helper.fin_format_moss_department_moss_status(MossDepartment.new(moss_status: MossDepartment::STATUS_DELETED))
    listed = helper.fin_format_moss_department_moss_status(MossDepartment.new)

    aggregate_failures do
      expect(deleted[:tooltip]).to be_present
      expect(listed).to be_nil
    end
  end
end
