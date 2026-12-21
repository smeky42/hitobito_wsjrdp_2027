# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# How the master-data lists show the status of a number (WsjrdpNumberStatus):
# a label, an icon and a light tint (shared/wsjrdp/_number_status_styles).
module Fin::NumberStatuses
  LABELS = {WsjrdpNumberStatus::STATUS_ACTIVE => "Aktiv", WsjrdpNumberStatus::STATUS_DEACTIVATED => "Deaktiviert",
            WsjrdpNumberStatus::STATUS_DELETED => "Gelöscht"}.freeze
  ICONS = {WsjrdpNumberStatus::STATUS_ACTIVE => "fas fa-circle", WsjrdpNumberStatus::STATUS_DEACTIVATED => "fas fa-adjust",
           WsjrdpNumberStatus::STATUS_DELETED => "far fa-circle"}.freeze

  OPTIONS = Wsjrdp::Filtering::Options.values(-> { LABELS.to_a })
  OWNER_OPTIONS = Wsjrdp::Filtering::Options.values(-> {
    Wsjrdp::Sync::NumberLinks::TIERS.map { |status| [status, Fin::MossOrganisationFilter.status_label(status)] }
  })

  def self.label(status) = LABELS.fetch(status.to_s, status.to_s)

  # The statuses a person may give a number that has `current`: deleting and
  # undeleting need the manage tier.
  def self.choosable(current, manage:)
    return LABELS.keys if manage
    return [current.to_s] if current.to_s == WsjrdpNumberStatus::STATUS_DELETED

    LABELS.keys - [WsjrdpNumberStatus::STATUS_DELETED]
  end

  def self.icon(status) = ICONS.fetch(status.to_s, "fas fa-question")

  def self.css_class(status) = "number-status-#{status}"

  # The filter attribute of a list's number status.
  def self.attribute(s)
    s.attribute key: :status, short_key: :st, label: "Status",
      type: Wsjrdp::Filtering::Types::ENUM, operators: %i[in not_in], column: :status, options: OPTIONS
  end

  # The filter attribute of the Moss status of a number's owner; a removed
  # owner counts as DELETED, a number without owner has none.
  def self.owner_attribute(s)
    s.attribute key: :owner_moss_status, short_key: :oms, label: "Moss-Status (Besitzer)",
      type: Fin::MossOrganisationFilter::STATUS, operators: %i[in not_in blank], column: :owner_moss_status,
      options: OWNER_OPTIONS
  end

  # The quick filter of a list: active numbers by default. A button takes a
  # solid icon by name; the styles draw the deleted one regular.
  STATUS_GROUP = {key: "status", multiple: true, attribute: "status", default: [WsjrdpNumberStatus::STATUS_ACTIVE],
                  all_title: "Alle wählen bzw. abwählen",
                  members: LABELS.map do |status, label|
                    {key: status, label: label, value: status, icon: ICONS.fetch(status).split.last.delete_prefix("fa-"),
                     css_class: "#{Wsjrdp::TableState::Filter::ICON_ONLY_CLASS} #{css_class(status)}"}
                  end}.freeze

  # The owner's Moss status as SQL over a number table aliased `number_table`
  # and its Moss table.
  def self.owner_moss_status_sql(moss_table, uuid_column, number_table)
    "(SELECT CASE WHEN o.moss_removed_at IS NULL THEN o.moss_status ELSE '#{Wsjrdp::Sync::NumberLinks::DELETED}' END " \
      "FROM #{moss_table} o WHERE o.#{uuid_column} = #{number_table}.moss_uuid)"
  end
end
