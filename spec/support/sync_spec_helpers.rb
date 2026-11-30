# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# For the Synchronisation specs: a stand-in for Wsjrdp::Moss::Client that
# answers every list from the made-up fixtures, and a folder for the files.
module SyncSpecHelpers
  FIXTURES = %w[spec/fixtures/files/moss/organisation_structure.json spec/fixtures/files/moss/master_data.json].freeze

  class FakeMossClient
    attr_reader :lists, :transcript

    # {path without v1/ => records}
    def self.lists
      FIXTURES.map { |file| JSON.parse(HitobitoWsjrdp2027::Wagon.root.join(file).read).except("_comment") }.reduce(:merge)
    end

    def initialize
      @lists = self.class.lists
      @transcript = Wsjrdp::Moss::Transcript.new
    end

    # A list read at once: its records and the total Moss would name.
    FakeList = Data.define(:records, :total_items) do
      def to_a = records.deep_dup
    end

    def list(path, params: {}, page_size: 100)
      records = lists.fetch(path.delete_prefix("v1/"))
      FakeList.new(records: records, total_items: records.size)
    end

    def all(path, **) = list(path, **).to_a

    def get(path, params: {}) = {"data" => lists.fetch(path.delete_prefix("v1/")).deep_dup}
  end

  def self.included(group)
    group.let(:client) { FakeMossClient.new }
    group.let(:lists) { client.lists }
    group.let!(:sync_root) { Pathname(Dir.mktmpdir) }
    group.before { allow(Wsjrdp::Sync::Files).to receive(:root).and_return(sync_root) }
    group.after { FileUtils.remove_entry(sync_root) }
  end
end
