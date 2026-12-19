# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe Wsjrdp2027::WebpackHelper do
  before do
    allow(helper).to receive(:wagon_image_pack_path) { |name| "/packs/#{name}" }
    allow(Wsjrdp2027::ServiceTokenHmacKeys).to receive(:stage).and_return(stage)
  end

  context "in production" do
    let(:stage) { "production" }

    it "links the wagon's favicon and apple touch icon instead of the core favicon" do
      tags = helper.wagon_favicon_pack_tag("favicon.ico")

      expect(tags).to include('href="/packs/wsjrdp-favicon.ico"',
        'rel="apple-touch-icon"', 'href="/packs/wsjrdp-apple-touch-icon.png"')
    end
  end

  context "in staging" do
    let(:stage) { "staging" }

    it "links the icon files with the suffix of the stage" do
      tags = helper.wagon_favicon_pack_tag("favicon.ico")

      expect(tags).to include("/packs/wsjrdp-favicon-staging.ico", "/packs/wsjrdp-apple-touch-icon-staging.png")
    end
  end
end
