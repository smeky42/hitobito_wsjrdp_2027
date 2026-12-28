# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe WsjrdpFormHelper do
  let(:view) do
    Class.new do
      include WsjrdpFormHelper
      attr_accessor :permitted_attrs
    end.new
  end

  it "counts a jsonb key as permitted whether it is listed flat or nested" do
    view.permitted_attrs = [:comment, :excluded_from_fee_reconciliation]
    expect(view.permitted_attr?(:excluded_from_fee_reconciliation)).to be(true)

    view.permitted_attrs = [:comment, {additional_info: [:excluded_from_fee_reconciliation]}]
    expect(view.permitted_attr?(:excluded_from_fee_reconciliation)).to be(true)
    expect(view.permitted_attr?(:comment)).to be(true)
    expect(view.permitted_attr?(:amount_eur)).to be(false)
  end

  describe "#return_url_or_fallback" do
    def return_url(url, referer: nil)
      view.define_singleton_method(:params) { {return_url: url} }
      view.define_singleton_method(:request) { Struct.new(:host, :referer).new("app.example", referer) }
      view.return_url_or_fallback("/fallback")
    end

    it "takes a path or an address of this site" do
      ["/fin/acc/4?z=25&q[a]=1", "https://app.example/fin/acc/4"].each do |url|
        expect(return_url(url)).to eq(url)
      end
    end

    it "takes no address that leaves the site or runs a script" do
      ["https://evil.example/x", "https://app.example.evil.example/", "//evil.example", "/\\evil.example",
        "/\t/evil.example", "javascript:alert(1)", "javascript://app.example/%0Aalert(1)", "/x y", "http://[",
        ["/x"], "", nil].each do |url|
        expect(return_url(url)).to eq("/fallback"), url.inspect
      end
    end

    it "takes the referer of this site instead of a refused address" do
      expect(return_url("//evil.example", referer: "https://app.example/fin")).to eq("https://app.example/fin")
      expect(return_url(nil, referer: "https://evil.example/")).to eq("/fallback")
    end
  end
end
