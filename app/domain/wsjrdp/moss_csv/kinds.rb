# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The known kinds of Moss export. To add one, add its entry to ALL.
module Wsjrdp::MossCsv::Kinds
  ALL = [
    Wsjrdp::MossCsv::Kind.build(:moss_users, {
      "name" => {titles: %w[name Name], required: true},
      "status" => {titles: %w[status Status], required: true},
      "email" => {titles: %w[email E-Mail], required: true},
      "phone" => {titles: %w[phone Telefonnummer], required: true},
      "team" => {titles: %w[team Team], required: true},
      "role" => {titles: %w[role Rolle], required: true},
      "bank_account" => {titles: %w[Bankverbindung], required: false}
    }),
    Wsjrdp::MossCsv::Kind.build(:moss_suppliers, {
      "number" => {titles: ["Supplier Number"], required: true},
      "name" => {titles: ["Supplier Name"], required: true},
      "account_holder_name" => {titles: ["Account Holder Name"], required: true},
      "type" => {titles: %w[Type], required: true},
      "verifier" => {titles: %w[Verifier], required: false}
    })
  ].freeze

  # The one kind whose required fields are all in the header, or nil.
  def self.detect(titles)
    matching = ALL.select { |kind| kind.matches?(titles) }
    return matching.first unless matching.size > 1

    raise Wsjrdp::MossCsv::Error.new("Die Kopfzeile passt zu mehreren Arten: #{matching.map(&:key).join(", ")}.",
      reason: :ambiguous_kind)
  end
end
