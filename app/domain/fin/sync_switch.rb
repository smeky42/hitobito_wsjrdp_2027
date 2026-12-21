# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A mark that a notice of the Synchronisation shows as it is now and lets
# one switch on and off.
#   permission  the ability action the record (or rights_of) needs
#   rights_of   the subject of the rights, when the record has none of its own
#   allowed     a further rule of the ability, the record and the new state
#   label       the text of a state; else fin.sync.switches.<key>.set / .unset
class Fin::SyncSwitch
  attr_reader :key, :model, :permission

  def initialize(key, model, read:, write:, permission: :update, rights_of: nil, allowed: nil, label: nil, validate: true)
    @key = key
    @model = model
    @read = read
    @write = write
    @permission = permission
    @rights_of = rights_of
    @allowed = allowed
    @label = label
    @validate = validate
  end

  def self.fetch(key) = ALL.fetch(key.to_s) { raise ActiveRecord::RecordNotFound }

  def on?(record) = @read.call(record) == true

  def label(record) = @label&.call(record) || I18n.t("fin.sync.switches.#{key}.#{on?(record) ? "set" : "unset"}")

  def rights_subject(record) = @rights_of || record

  def allowed?(ability, record, on)
    subject = rights_subject(record)
    ability.can?(permission, subject) && (@allowed.nil? || @allowed.call(ability, subject, record, on))
  end

  def change!(record, on)
    @write.call(record, on)
    record.save!(validate: @validate)
  end

  # Switches a number between active and deactivated; only the manage tier
  # switches a deleted one.
  def self.number_status(key, model, rights_of: nil)
    status = ->(on) { on ? WsjrdpNumberStatus::STATUS_ACTIVE : WsjrdpNumberStatus::STATUS_DEACTIVATED }
    new(key, model, rights_of: rights_of, read: ->(number) { number.status == WsjrdpNumberStatus::STATUS_ACTIVE },
      write: ->(number, on) { number.status = status.call(on) },
      allowed: ->(ability, subject, number, on) {
        Fin::NumberStatuses.choosable(number.status, manage: ability.can?(:admin_finance, subject)).include?(status.call(on))
      },
      label: ->(number) { Fin::NumberStatuses.label(number.status) })
  end

  # Marks of a person are saved without its other validations: only the mark changes.
  def self.person_mark(key)
    new(key, Person, permission: :update_moss_email, validate: false,
      read: ->(person) { person.public_send(key) }, write: ->(person, on) { person.public_send(:"#{key}=", on) })
  end

  ALL = [
    person_mark("moss_access_without_contract"),
    person_mark("moss_user_not_needed"),
    new("person_not_needed", MossUser, read: :person_not_needed.to_proc,
      write: ->(user, on) { user.person_not_needed = on }),
    new("fin_account_active", WsjrdpFinAccount, read: ->(account) { account.status == "active" },
      write: ->(account, on) { account.status = on ? "active" : "closed" },
      allowed: ->(_ability, _subject, account, _on) { account.status != "deleted" },
      label: :status_display.to_proc),
    number_status("cost_center_active", WsjrdpCostCenter),
    number_status("sphere_active", WsjrdpSphere, rights_of: WsjrdpCostCenter),
    number_status("ledger_account_active", WsjrdpLedgerAccount),
    number_status("personal_account_active", WsjrdpPersonalAccount)
  ].index_by(&:key).freeze

  def self.for_number(model) = ALL.values.find { |switch| switch.model == model && switch.key.end_with?("_active") }
end
