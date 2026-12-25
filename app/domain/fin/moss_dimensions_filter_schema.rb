# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The Moss dimensions dataset for the generic CNF filter
# (doc/wsjrdp/generic_filter_builder.md). Every condition is SQL on
# `moss_dimensions`.
module Fin::MossDimensionsFilterSchema
  extend Wsjrdp::Filtering::FilterSchema

  KNOWN_STATUSES = [MossDimension::STATUS_ACTIVE, MossDimension::STATUS_DELETED].freeze

  STATUS_OPTIONS = Fin::MossOrganisationFilter.status_options(MossDimension, KNOWN_STATUSES)

  SCHEMA = Wsjrdp::Filtering::Schema.define do |s|
    s.attribute key: :name, short_key: :q, label: "Name",
      type: Wsjrdp::Filtering::Types::TEXT, operators: Fin::MossOrganisationFilter::TEXT_OPERATORS,
      column: :effective_name
    s.attribute key: :moss_name, short_key: :mn, label: "Name in Moss",
      type: Wsjrdp::Filtering::Types::TEXT, operators: Fin::MossOrganisationFilter::TEXT_OPERATORS,
      column: :name
    s.attribute key: :status, short_key: :st, label: "Status",
      type: Fin::MossOrganisationFilter::STATUS, operators: %i[in not_in blank],
      column: :moss_status, options: STATUS_OPTIONS
    Fin::MossOrganisationFilter.common_attributes(s, "moss_dimensions")
  end

  # Quick filter on the status: all but deleted dimensions by default.
  STATUS_GROUP = {key: "status", multiple: true, attribute: "status", default: %w[active others],
                  all_title: "Alle wählen bzw. abwählen",
                  members: [
                    {key: "active", label: "Aktiv", value: MossDimension::STATUS_ACTIVE},
                    {key: "deleted", label: "Gelöscht", value: MossDimension::STATUS_DELETED},
                    {key: "others", label: "Andere Status", others: true, title: "Andere Status und ohne Status"}
                  ]}.freeze

  QUICK_FILTER = {fixed_groups: [STATUS_GROUP]}.freeze

  def self.bound(except: nil)
    SCHEMA.bind(MossDimension.all, except: except)
  end
end
