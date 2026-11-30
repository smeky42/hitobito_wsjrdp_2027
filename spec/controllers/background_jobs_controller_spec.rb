# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe BackgroundJobsController, type: :controller do
  before_all(setup_fixtures: true) {}

  # The fixture "admin" leads the root group but has no :admin permission.
  let_it_be(:admin) { Fabricate(Group::Root::Admin.name.to_sym, group: groups(:root)).person }

  it "shows the page to an admin" do
    sign_in(admin)

    get :index

    expect(response).to have_http_status(:ok)
  end

  it "refuses anyone else" do
    sign_in(people(:yp_a_1))

    expect { get :index }.to raise_error(CanCan::AccessDenied)
  end
end
