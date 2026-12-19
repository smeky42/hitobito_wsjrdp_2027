# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossCsv
  # What the parts of a CSV run fetch from: the files read, by kind, and a
  # Moss client for lookups, made only when a part asks for it. The run then
  # keeps the credential it read with.
  class Input
    attr_writer :run

    def initialize(files, account_key: nil)
      @files = files
      @account_key = account_key.presence
    end

    def file(kind) = @files.fetch(kind)

    def kinds = @files.keys

    def lookup_possible? = !@account_key.nil?

    def client
      raise ArgumentError, "no Moss account chosen" unless lookup_possible?

      @client ||= begin
        credential = Wsjrdp::Sync::MossApi.credential(@account_key)
        record(credential)
        Wsjrdp::Sync::MossApi.client(credential)
      end
    end

    def transcript = @client&.transcript || (@transcript ||= Wsjrdp::Moss::Transcript.new)

    private

    def record(credential)
      @run&.update_columns(credential_kind: credential.kind&.name, account_key: credential.account_key,
        credential_id: credential.version_id, credential_source: Wsjrdp::Sync::MossApi.credential_source(@account_key))
    end
  end
end
