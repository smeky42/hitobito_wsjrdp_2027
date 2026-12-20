# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe MossUser do
  it "knows Moss's stand-in for a deleted user by its first name or its e-mail", :aggregate_failures do
    expect(described_class.deleted_placeholder?(" Deleted.User ", "x@example.org")).to be(true)
    expect(described_class.deleted_placeholder?(nil, " deleted.user.a1765bcc-5211 ")).to be(true)
    expect(described_class.deleted_placeholder?("Anna", "deleted.user@example.org")).to be(false)
    expect(described_class.deleted_placeholder?(nil, nil)).to be(false)
  end
end
