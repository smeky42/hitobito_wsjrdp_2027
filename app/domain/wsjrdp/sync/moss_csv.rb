# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync
  # The parts that read CSV exports of Moss. A run starts from uploaded
  # files; a part may look records up in the Moss API with a moss_api
  # account, read only.
  module MossCsv
    KIND = "moss_csv"

    # The parts for the kinds of file given, in the order of the registry.
    def self.parts_for(kinds)
      Wsjrdp::Sync.parts_of(KIND).select { |part| kinds.include?(part.csv_kind) }
    end

    # The accounts a lookup may use; the read-only ones first.
    def self.account_keys
      MossApi.account_keys.sort_by { |key| [(MossApi.credential(key).try(:[], :scope) == "read") ? 0 : 1, key] }
    end
  end
end
