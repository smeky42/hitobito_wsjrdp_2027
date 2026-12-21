# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# One kind of Moss export. A file is of this kind when its header has a
# column for every required field. other_columns: each row also keeps the
# columns without a field, by title.
Wsjrdp::MossCsv::Kind = Data.define(:key, :fields, :other_columns) do
  def self.build(key, fields, other_columns: false)
    new(key:, fields: fields.map { |name, spec| Wsjrdp::MossCsv::Field.new(name:, **spec) }.freeze, other_columns:)
  end

  def field_for(title) = fields.find { |field| field.titles.include?(title) }

  def matches?(titles) = fields.select(&:required).all? { |field| titles.intersect?(field.titles) }
end
