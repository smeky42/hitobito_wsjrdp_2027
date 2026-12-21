# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# How the header's columns map to the fields of a kind. The first column of
# a field wins; a later column with the same field or title is a duplicate.
# A kind with other_columns keeps the columns without a field under
# OTHER_COLUMNS instead of ignoring them.
class Wsjrdp::MossCsv::Columns
  OTHER_COLUMNS = "other_columns"

  attr_reader :ignored, :duplicates

  def initialize(titles, kind)
    @indexes = {}
    @others = {}
    @ignored = []
    @duplicates = []
    seen = {}
    titles.each_with_index do |title, index|
      next if title.empty?

      field = kind&.field_for(title)&.name
      if seen.key?(title) || (field && @indexes.key?(field))
        @duplicates |= [title]
      elsif field
        @indexes[field] = index
      elsif kind&.other_columns
        @others[title] = index
      else
        @ignored << title
      end
      seen[title] = true
    end
  end

  def fields = @indexes.keys

  def row(values)
    row = @indexes.transform_values { |index| values[index].to_s.strip }
    row[OTHER_COLUMNS] = @others.transform_values { |index| values[index].to_s.strip } if @others.any?
    row
  end
end
