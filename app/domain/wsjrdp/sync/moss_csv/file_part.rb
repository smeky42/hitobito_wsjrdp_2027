# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Sync::MossCsv
  # A part that reads one kind of CSV file (csv_kind).
  # Its data: the rows and what the reader found out about the file.
  class FilePart < Wsjrdp::Sync::Part
    self.source = KIND
    class_attribute :csv_kind, instance_writer: false
    # The column a notice is about, by its code.
    class_attribute :notice_fields, instance_writer: false, default: {}.freeze

    def fetch(input)
      result = input.file(csv_kind)
      {"rows" => result.rows, "file" => {"filename" => result.filename, "encoding" => result.encoding,
                                         "delimiter" => result.delimiter, "row_count" => result.row_count,
                                         "fields" => result.fields, "ignored_columns" => result.ignored_columns,
                                         "duplicate_columns" => result.duplicate_columns}}
    end

    private

    def rows(data) = Array(data["rows"])
  end
end
