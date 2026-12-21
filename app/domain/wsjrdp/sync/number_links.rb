# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync
  # The owner of each number (doc/fin/sync.md, "Owner of a number"): from
  # the Moss records and the number rows of one table, the changes to the
  # rows and what to report. Reads and writes nothing.
  class NumberLinks
    TIERS = %w[ACTIVE DEACTIVATED DELETED].freeze
    DELETED = "DELETED"

    # status_before: the Moss status before the write, nil for a new record.
    Candidate = Data.define(:uuid, :code, :name, :moss_status, :removed, :status_before) do
      def initialize(uuid:, code:, name:, moss_status:, removed: false, status_before: nil) = super

      # A removed record counts as DELETED.
      def status = removed ? DELETED : moss_status

      def tier = TIERS.index(status) || TIERS.index(DELETED)

      def live? = tier < TIERS.index(DELETED)
    end
    Row = Data.define(:number, :moss_uuid, :status, :name)
    # action: "update" or "create"; values: update {column => [old, new]},
    # create {column => new}.
    Link = Data.define(:action, :number, :values)
    # Several candidates of the best tier and none the current owner.
    Tie = Data.define(:number, :uuids)
    # links: the changes; ties; owners: {uuid => number} afterwards; without_number:
    # the live records whose code gives no number; kept_active: {uuid => number} of
    # the booked numbers that stay active although their owner left ACTIVE.
    Result = Data.define(:links, :ties, :owners, :without_number, :kept_active)

    # number_of: the number a code gives, nil when none; booked: the numbers with bookings.
    def initialize(candidates, rows, number_of:, booked: Set.new)
      @candidates = candidates
      @rows = rows.index_by(&:number)
      @number_of = number_of
      @booked = booked
      @kept_active = {}
    end

    def call
      by_number = @candidates.group_by { |candidate| @number_of.call(candidate.code) }
      without_number = by_number.delete(nil).to_a.select(&:live?).map(&:uuid)
      numbers = (by_number.keys + @rows.values.select(&:moss_uuid).map(&:number)).uniq.sort
      elected = numbers.to_h { |number| [number, elect(number, by_number.fetch(number, []))] }
      owners = owners(elected)
      links = numbers.filter_map { |number| link(number, owners[number]) }
      Result.new(links: links, ties: elected.values.filter_map(&:last), owners: owners.filter_map { |number, owner| [uuid_of(owner), number] if owner }.to_h,
        without_number: without_number, kept_active: @kept_active)
    end

    private

    def candidates_by_uuid = @candidates_by_uuid ||= @candidates.index_by(&:uuid)

    # [winner or nil, kept (the current owner stays), tie or nil]
    def elect(number, given)
      owner = @rows[number]&.moss_uuid
      eligible = given.select { |candidate| candidate.live? || candidate.uuid == owner }
      best = eligible.group_by(&:tier).min_by(&:first)&.last || []
      return [best.first, false, nil] if best.one?
      return [candidates_by_uuid[owner], false, nil] if best.any? { |candidate| candidate.uuid == owner }
      return [nil, false, nil] if best.empty?

      [owner && (candidates_by_uuid[owner] || owner), true, Tie.new(number, best.map(&:uuid).sort)]
    end

    # {number => owner afterwards}; a kept owner that wins another number keeps that one only.
    def owners(elected)
      winners = elected.filter_map { |_, (owner, kept, _)| uuid_of(owner) if owner && !kept }.to_set
      elected.transform_values do |owner, kept, _|
        (kept && winners.include?(uuid_of(owner))) ? nil : owner
      end
    end

    def uuid_of(owner) = owner.is_a?(Candidate) ? owner.uuid : owner

    def link(number, owner)
      row = @rows[number]
      return create(number, owner) unless row

      uuid = uuid_of(owner)
      values = {"moss_uuid" => [row.moss_uuid, uuid], "status" => [row.status, status(row, owner)],
                "name" => [row.name, name(row, owner)]}.reject { |_, (old, new)| old == new }
      Link.new(action: "update", number: number, values: values) if values.any?
    end

    def create(number, owner)
      return unless owner.is_a?(Candidate) && owner.status == TIERS.first

      Link.new(action: "create", number: number,
        values: {"number" => number, "name" => owner.name, "status" => "active", "moss_uuid" => owner.uuid})
    end

    # The owner's Moss status when it differs from the one before, else the row's.
    # A booked active number stays active.
    def status(row, owner)
      before = candidates_by_uuid[row.moss_uuid]&.status_before if row.moss_uuid
      after = owner.status if owner.is_a?(Candidate)
      return row.status unless TIERS.include?(after) && after != before
      return after.downcase unless after != TIERS.first && row.status == "active" && @booked.include?(row.number)

      @kept_active[owner.uuid] = row.number
      row.status
    end

    # The Moss name when the row has none, or the same in CP1252 only.
    def name(row, owner)
      moss = owner.name if owner.is_a?(Candidate)
      return row.name if moss.blank?
      return moss if row.name.blank? || Wsjrdp::Cp1252.equivalent?(row.name, moss)

      row.name
    end
  end
end
