# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Standalone: the link step is pure and needs neither the app nor a database.
# The real namespace file is loaded, so the app still finds its methods when
# other specs boot it in the same run.
require "active_support"
require "active_support/core_ext"
module Wsjrdp; end
require_relative "../../../../app/domain/wsjrdp/sync"
require_relative "../../../../app/domain/wsjrdp/cp1252"
require_relative "../../../../app/domain/wsjrdp/sync/number_links"

describe Wsjrdp::Sync::NumberLinks do
  def candidate(uuid, code, status = "ACTIVE", name: "Name #{uuid}", removed: false, before: status)
    described_class::Candidate.new(uuid: uuid, code: code, name: name, moss_status: status, removed: removed,
      status_before: before)
  end

  def row(number, uuid = nil, status: "active", name: "Name #{uuid}") = described_class::Row.new(number, uuid, status, name)

  def links(candidates, rows, booked: Set.new)
    described_class.new(candidates, rows, number_of: ->(code) { code[/\A\d+\z/] }, booked: booked).call
  end

  def values(result) = result.links.to_h { |link| [link.number, link.values] }

  it "reports the live records whose code gives no number" do
    result = links([candidate("a", "A-1"), candidate("b", "B-1", "DELETED"), candidate("c", "C-1", removed: true)], [])

    expect(result).to have_attributes(links: [], without_number: ["a"])
  end

  it "takes a deleted or removed record only as the current owner" do
    result = links([candidate("old", "1", "DELETED", before: "ACTIVE"), candidate("gone", "2", removed: true)],
      [row("1", "old"), row("2")])

    expect(values(result)).to eq("1" => {"status" => %w[active deleted]})
  end

  it "gives the number to the one candidate of the best tier, also against a current owner of a lower tier" do
    result = links([candidate("old", "1", "DEACTIVATED"), candidate("new", "1", before: nil)], [row("1", "old", status: "deactivated")])

    expect(values(result)).to eq("1" => {"moss_uuid" => %w[old new], "status" => %w[deactivated active]})
  end

  it "keeps the current owner among several candidates of the best tier, and the owner or none otherwise, with a notice" do
    result = links([candidate("old", "1"), candidate("x", "1"), candidate("y", "2"), candidate("z", "2")],
      [row("1", "old"), row("2", "dangling")])

    aggregate_failures do
      expect(result.links).to eq([])
      expect(result.ties).to eq([described_class::Tie.new("2", %w[y z])])
      expect(result.owners).to eq("old" => "1", "dangling" => "2")
    end
  end

  it "lets a kept owner go when it wins another number" do
    result = links([candidate("a", "2"), candidate("x", "1"), candidate("y", "1")], [row("1", "a"), row("2")])

    expect(values(result)).to eq("1" => {"moss_uuid" => ["a", nil]}, "2" => {"moss_uuid" => [nil, "a"]})
  end

  it "frees a number without candidates and keeps its status" do
    expect(values(links([], [row("1", "gone", status: "deleted")]))).to eq("1" => {"moss_uuid" => ["gone", nil]})
  end

  it "creates the row of an active record only" do
    result = links([candidate("a", "1"), candidate("d", "2", "DEACTIVATED")], [])

    expect(result.links).to eq([described_class::Link.new(action: "create", number: "1",
      values: {"number" => "1", "name" => "Name a", "status" => "active", "moss_uuid" => "a"})])
  end

  it "sets the status only when the owner's Moss status differs from the one before" do
    result = links([candidate("old", "1", "DELETED", before: "ACTIVE"), candidate("new", "1", before: nil),
      candidate("same", "2", "DEACTIVATED")], [row("1", "old"), row("2", "same", status: "active")])

    expect(values(result)).to eq("1" => {"moss_uuid" => %w[old new]})
  end

  it "keeps a booked active number active when its owner leaves ACTIVE, and reports it" do
    result = links([candidate("a", "1", "DEACTIVATED", before: "ACTIVE"), candidate("b", "2", "DELETED", before: "ACTIVE"),
      candidate("c", "3", "ACTIVE", before: "DEACTIVATED")],
      [row("1", "a"), row("2", "b"), row("3", "c", status: "deactivated")], booked: Set["1", "2", "3"])

    aggregate_failures do
      expect(values(result)).to eq("3" => {"status" => %w[deactivated active]})
      expect(result.kept_active).to eq("a" => "1", "b" => "2")
    end
  end

  it "writes the Moss name onto a blank name or one that is the same in CP1252 only" do
    rows = [row("1", "a", name: ""), row("2", "b", name: "Hostel Gdansk"), row("3", "c", name: "Eigener Name")]
    result = links([candidate("a", "1", name: "Neu"), candidate("b", "2", name: "Hostel Gdańsk"),
      candidate("c", "3", name: "Moss-Name")], rows)

    aggregate_failures do
      expect(values(result)).to eq("1" => {"name" => ["", "Neu"]}, "2" => {"name" => ["Hostel Gdansk", "Hostel Gdańsk"]})
      expect(Wsjrdp::Cp1252.transliterate("Łódź Straße Ærø ẞ")).to eq("Lódz Straße Ærø SS")
    end
  end
end
