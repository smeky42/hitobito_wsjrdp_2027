# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The Moss status of each change of a master-data part once it is written,
# {key id => status}: a Moss record's own, a number row's that of its owner.
# A removed record counts as DELETED; a number without owner has none.
class Fin::SyncChangeStatuses
  DELETED = Wsjrdp::Sync::NumberLinks::DELETED

  def initialize(part_class, changes)
    api = part_class.try(:api_part_class) || part_class
    @model = api.model
    @uuid_column = api.uuid_column
    @number_model = api.try(:number_model)
    @changes = changes
  end

  def call
    record_changes, number_changes = @changes.partition { |change| uuid?(change.key) }
    statuses = record_statuses(record_changes)
    owners = number_owners(number_changes)
    missing = owners.values.compact.uniq - statuses.keys
    known = statuses.merge(current(missing).transform_values { |status, removed| removed ? DELETED : status })
    statuses.merge(owners.transform_values { |uuid| known[uuid] if uuid })
  end

  private

  def uuid?(key) = Wsjrdp::Sync::Plan::UUID_PATTERN.match?(key.to_s)

  def record_statuses(changes)
    current = current(changes.map { |change| change.key.to_s.downcase })
    changes.to_h do |change|
      uuid = change.key.to_s.downcase
      status, removed = current[uuid]
      [uuid, status_after(change, status, removed)]
    end
  end

  def status_after(change, status, removed)
    return DELETED if change.action == "remove" || (change.action == "update" && removed)

    written(change, "moss_status") || status
  end

  # {number key => owner UUID afterwards}
  def number_owners(changes)
    return {} if changes.empty? || @number_model.nil?

    numbers = changes.map { |change| number(change) }
    current = @number_model.where(number: numbers).pluck(:number, :moss_uuid).to_h
    changes.to_h do |change|
      owner = change.values.key?("moss_uuid") ? written(change, "moss_uuid") : current[number(change)]
      [change.key.to_s, owner&.downcase]
    end
  end

  def number(change) = change.key.to_s.delete_prefix(Wsjrdp::Sync::MossApi::MasterPart::NUMBER_KEY)

  # The value a change writes into a column, nil when it writes none there.
  def written(change, column)
    value = change.values.to_h[column]
    (change.action == "create") ? value : Array(value).last
  end

  # {UUID => [Moss status, removed?]} as the table holds them.
  def current(uuids)
    return {} if uuids.empty?

    @model.where(@uuid_column => uuids).pluck(@uuid_column, :moss_status, :moss_removed_at)
      .to_h { |uuid, status, removed_at| [uuid.downcase, [status, removed_at.present?]] }
  end
end
