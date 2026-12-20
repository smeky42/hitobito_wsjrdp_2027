# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe PeopleController, type: :controller do
  let(:yp) { people(:yp_a_1) }

  def update_as(user)
    sign_in(user)
    put :update, params: {group_id: yp.primary_group_id, id: yp.id,
                          person: {moss_access_without_contract: "1", moss_user_not_needed: "1"}}
    yp.reload
  end

  it "saves the flags for whoever may edit the Moss e-mail", :aggregate_failures do
    update_as(Fabricate(Group::Root::Admin.name.to_sym, group: groups(:root)).person)

    expect(yp.moss_access_without_contract).to be(true)
    expect(yp.moss_user_not_needed).to be(true)
  end

  it "ignores them from the person's own form", :aggregate_failures do
    update_as(yp)

    expect(yp.moss_access_without_contract).to be(false)
    expect(yp.moss_user_not_needed).to be(false)
  end
end
