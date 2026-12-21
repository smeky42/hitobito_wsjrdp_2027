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
      "status" => {titles: %w[Status], required: false},
      "vat_id" => {titles: ["Vat ID"], required: false},
      "iban" => {titles: %w[IBAN], required: false},
      "bic" => {titles: %w[SWIFT-Code], required: false},
      "currency" => {titles: %w[Currency], required: false},
      "payment_method" => {titles: ["Payment Method"], required: false},
      "expense_account_code" => {titles: ["Expense account code"], required: false},
      "cost_center_number" => {titles: ["Cost Center Number"], required: false},
      "cost_carrier_number" => {titles: ["Cost Carrier Number"], required: false},
      "team_name" => {titles: ["Team Name"], required: false},
      "country" => {titles: %w[Country], required: false},
      "street" => {titles: %w[Street], required: false},
      "address_second_line" => {titles: ["Second line"], required: false},
      "post_code" => {titles: ["Post code"], required: false},
      "city" => {titles: %w[City], required: false}
    }, other_columns: true),
    Wsjrdp::MossCsv::Kind.build(:moss_cost_centers, {
      "number" => {titles: ["Cost Center Number"], required: true},
      "name" => {titles: ["Cost Center Name"], required: true},
      "status" => {titles: %w[Status], required: true},
      "manager" => {titles: %w[Manager], required: true}
    }),
    Wsjrdp::MossCsv::Kind.build(:moss_cost_carriers, {
      "number" => {titles: ["Cost Carrier Number"], required: true},
      "name" => {titles: ["Cost Carrier Name"], required: true},
      "status" => {titles: %w[Status], required: true},
      "manager" => {titles: %w[Manager], required: true}
    }),
    Wsjrdp::MossCsv::Kind.build(:moss_expense_accounts, {
      "number" => {titles: ["Expense Account - Number"], required: true},
      "name" => {titles: %w[Name], required: true},
      "category" => {titles: %w[Category], required: true},
      "status" => {titles: %w[Status], required: true}
    }, other_columns: true)
  ].freeze

  # The one kind whose required fields are all in the header, or nil.
  def self.detect(titles)
    matching = ALL.select { |kind| kind.matches?(titles) }
    return matching.first unless matching.size > 1

    raise Wsjrdp::MossCsv::Error.new("Die Kopfzeile passt zu mehreren Arten: #{matching.map(&:key).join(", ")}.",
      reason: :ambiguous_kind)
  end
end
