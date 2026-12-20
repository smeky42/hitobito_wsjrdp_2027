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
    # Statuses the whole list leaves out but its total counts; a list by
    # status still has them.
    attr_accessor :left_out
    # {status => count} a list names in its total but does not give; the
    # key nil stands for the whole list.
    attr_accessor :hidden

    # {path without v1/ => records}
    def self.lists
      FIXTURES.map { |file| JSON.parse(HitobitoWsjrdp2027::Wagon.root.join(file).read).except("_comment") }.reduce(:merge)
    end

    def initialize
      @lists = self.class.lists
      @transcript = Wsjrdp::Moss::Transcript.new
      @left_out = []
      @hidden = {}
    end

    # A list read at once: its records and the total Moss would name.
    FakeList = Data.define(:records, :total_items) do
      def to_a = records.deep_dup
    end

    def list(path, params: {}, page_size: 100)
      all = lists.fetch(path.delete_prefix("v1/"))
      status = params[:status]
      records = all.select { |record| status ? record["status"] == status : !left_out.include?(record["status"]) }
      total = status.nil? ? all.size : records.size
      FakeList.new(records: records, total_items: total + hidden.fetch(status, 0))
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
