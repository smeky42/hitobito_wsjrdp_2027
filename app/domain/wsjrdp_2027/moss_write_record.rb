# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027
  # One write to Moss on behalf of a person, kept as a JSON file: what was
  # asked, every request and answer (secrets cut out, personal data kept),
  # and how it ended. Written as "pending" before the call and again after
  # every step, so a process that dies midway leaves what it got so far; a
  # second attempt for the same person waits until someone has looked.
  #
  #   record = Wsjrdp2027::MossWriteRecord.start(person, action: "create_supplier", data: {...})
  #   record.finish(outcome: "created", data: {...}, exchanges: client.transcript.exchanges)
  class MossWriteRecord
    # Created in Moss, not yet stored in Hitobito: Wsjrdp2027::MossSupplierCompletion
    # takes these on.
    OPEN = %w[created_without_number created_not_stored].freeze
    # Outcomes after which no further attempt is made for the person.
    BLOCKING = (%w[pending created unclear] + OPEN).freeze
    NAME = /\A\d{8}T\d{12}Z_person-\d+_[a-z_]+\.json\z/

    attr_reader :path

    def self.root = HitobitoWsjrdp2027::Wagon.root.join(Rails.env.test? ? "tmp/moss_writes" : "private/moss/writes")

    def self.for(person, action)
      Dir.glob(root.join("*_person-#{person.id}_#{action}.json")).sort.map { |path| new(Pathname(path)) }
    end

    # The record that stops a further attempt, if any.
    def self.blocking(person, action) = self.for(person, action).reverse.find { |record| BLOCKING.include?(record.outcome) }

    # The person's record still to be completed, if any.
    def self.open_for(person, action) = self.for(person, action).reverse.find(&:open?)

    # Every record still to be completed.
    def self.open(action) = Dir.glob(root.join("*_#{action}.json")).sort.map { |path| new(Pathname(path)) }.select(&:open?)

    # The record of a file name, as a job keeps it; nil for any other name.
    def self.named(name) = (new(root.join(name)) if NAME.match?(name.to_s) && root.join(name).file?)

    # Runs the block with the person's records locked, so two requests never
    # both find no attempt and both start one.
    def self.with_person_lock(person, action, &)
      FileUtils.mkdir_p(root)
      locked(root.join(".person-#{person.id}_#{action}.lock"), &)
    end

    def self.locked(lock_path)
      lock_path.open(File::RDWR | File::CREAT) do |file|
        file.flock(File::LOCK_EX)
        yield
      end
    end

    def self.start(person, action:, data:)
      FileUtils.mkdir_p(root)
      path = root.join("#{Time.now.utc.strftime("%Y%m%dT%H%M%S%6NZ")}_person-#{person.id}_#{action}.json")
      new(path).tap { |record|
        record.write({"person_id" => person.id, "action" => action, "outcome" => "pending",
                      "started_at" => Time.now.utc.iso8601(3)}.merge(data))
      }
    end

    def initialize(path)
      @path = path
    end

    def name = path.basename.to_s

    def content = JSON.parse(path.read)

    def outcome = content["outcome"]

    def open? = OPEN.include?(outcome)

    # Runs the block with the file locked, so the request, the job and the
    # sync never complete the same record at once.
    def with_lock(&) = self.class.locked(path.dirname.join(".#{name}.lock"), &)

    def update(data) = write(content.merge(data))

    def started_at = content["started_at"]

    # The step about to run and the exchanges so far.
    def progress(step:, exchanges:)
      write(content.merge("step" => step, "exchanges" => exchanges.map(&:to_h)))
    end

    def finish(outcome:, data: {}, exchanges: [])
      write(content.merge("outcome" => outcome, "finished_at" => Time.now.utc.iso8601(3),
        "exchanges" => exchanges.map(&:to_h)).merge(data))
    end

    # Exchanges of a later step added to those recorded so far.
    def append(outcome:, data: {}, exchanges: [])
      finish(outcome: outcome, data: data, exchanges: Array(content["exchanges"]) + exchanges.map(&:to_h))
    end

    # Whole or not at all, so a reader never finds half a file.
    def write(content)
      temporary = path.dirname.join(".#{name}.tmp")
      temporary.write(JSON.pretty_generate(content.as_json))
      temporary.rename(path)
    end
  end
end
