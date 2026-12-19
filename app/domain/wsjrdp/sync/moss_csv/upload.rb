# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossCsv
  # Starts a run from uploaded files: reads each, keeps the known ones as
  # temporary documents of the run and runs the parts of their kinds. An
  # unknown or unreadable file is named on the run and discarded. Refused
  # before anything is written: two files of one kind, a known file whose
  # name the document store refuses, or no known file.
  class Upload
    Item = Data.define(:filename, :bytes)

    class Refused < StandardError
      attr_reader :code, :filenames

      def initialize(code, filenames)
        @code = code
        @filenames = filenames
        super("#{code}: #{filenames.join(", ")}")
      end
    end

    # files: [Upload::Item]; origin: ui or api.
    def initialize(files:, actor:, origin:, account_key: nil, dry_run: false, service_token: nil, now: Time.current)
      @files = files
      @actor = actor
      @origin = origin
      @account_key = account_key
      @dry_run = dry_run
      @service_token = service_token
      @now = now
    end

    def call
      known, discarded = read_all
      raise Refused.new(:nothing_known, discarded.pluck("filename")) if known.empty?

      input = Input.new(known.transform_values(&:last), account_key: @account_key)
      Wsjrdp::Sync::Start.new(source: KIND, selection: Wsjrdp::Sync::MossCsv.parts_for(known.keys).map(&:key),
        client: input, actor: @actor, dry_run: @dry_run, now: @now,
        prepare: ->(run) { prepare(run, input, known, discarded) }).call
    end

    private

    # [{kind => [file, result]}, [{"filename", "size", "reason"}]]
    def read_all
      read = @files.map { |file| [file, read(file)] }
      results, failures = read.partition { |_, result| result.is_a?(Wsjrdp::MossCsv::Result) && result.known? }
      results.group_by { |_, result| result.kind }.each_value do |same|
        raise Refused.new(:duplicate_kind, same.map { |file, _| file.filename }) if same.size > 1
      end
      refused = results.map(&:first).select { |file| Wsjrdp2027::UploadFilename.refusal(file.filename) }
      raise Refused.new(:invalid_filename, refused.map { |file| storable(file.filename) }) if refused.any?

      known = results.to_h { |file, result| [result.kind, [file, result]] }
      [known, failures.map { |file, result| discarded(file, result) }]
    end

    def read(file)
      Wsjrdp::MossCsv.read(file.bytes, filename: file.filename)
    rescue Wsjrdp::MossCsv::Error => e
      e
    end

    def discarded(file, result)
      reason = result.is_a?(Wsjrdp::MossCsv::Error) ? result.message : I18n.t("fin.sync.moss_csv.unknown_file")
      {"filename" => storable(file.filename), "size" => file.bytes.bytesize, "reason" => reason}
    end

    # As jsonb takes it: no NUL, no invalid UTF-8.
    def storable(filename) = Wsjrdp2027::UploadFilename.utf8(filename).scrub.gsub(/\p{Cc}/, "\uFFFD")

    def prepare(run, input, known, discarded)
      input.run = run
      run.update!(additional_info: run.additional_info.merge("discarded_files" => discarded))
      known.each_value do |file, result|
        Wsjrdp::Sync::Uploads.store!(run, StringIO.new(file.bytes), filename: file.filename, kind: result.kind,
          origin: @origin, by: @actor, service_token: @service_token)
      end
    end
  end
end
