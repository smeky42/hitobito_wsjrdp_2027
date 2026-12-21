# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The personal accounts named "TN <person id>" that stand for no person yet,
# and the person each one names, in three groups: the IBAN matches, it does
# not, the person was rejected. Besides them, every account linked to a
# person, with that person (#linked), and those of them whose bank details
# differ from the refund account (#deviating).
class Fin::PersonalAccountPersonLinks
  NAME_PATTERN = /\A#{Wsjrdp2027::RefundCreditor::NAME_PREFIX} (\d+)\z/
  NAME_SQL_PATTERN = "^#{Wsjrdp2027::RefundCreditor::NAME_PREFIX} [0-9]+$"

  # iban_source: :sepa or :refund where the account's IBAN matches one of the
  # person's, else nil. bank_deviations: field => refund account value.
  Row = Data.define(:account, :person, :iban_source, :moss_count, :bank_deviations) do
    def key = account.number

    def iban_match? = !iban_source.nil?
  end

  def self.named_person_id(name) = NAME_PATTERN.match(name.to_s)&.then { |match| match[1].to_i }

  def self.normalized_iban(iban) = iban.to_s.gsub(/\s/, "").upcase.presence

  def self.iban_source(account_iban, sepa_iban:, refund_iban:)
    iban = normalized_iban(account_iban)
    return nil if iban.nil?
    return :sepa if iban == normalized_iban(sepa_iban)

    :refund if iban == normalized_iban(refund_iban)
  end

  def matching = unlinked.select { |row| open?(row) && row.iban_match? }

  def not_matching = unlinked.select { |row| open?(row) && !row.iban_match? }

  def denied = unlinked.select { |row| denied?(row) }

  def find(number) = unlinked.find { |row| row.key == number.to_s }

  def linked
    @linked ||= accounts.select { |account| account.represented_person_id.present? }
      .filter_map { |account| row(account, people[account.represented_person_id]) }
  end

  def deviating = linked.select { |row| row.bank_deviations.any? }

  def open?(row) = !denied?(row)

  private

  def denied?(row) = row.account.denied_represented_person_ids.include?(row.person.id)

  def unlinked
    @unlinked ||= accounts.select { |account| account.represented_person_id.nil? }
      .filter_map { |account| row(account, people[self.class.named_person_id(account.name)]) }
  end

  def row(account, person)
    return nil if person.nil?

    Row.new(account: account, person: person, moss_count: moss_counts.fetch(account.number, 0),
      iban_source: self.class.iban_source(account.bank_details&.iban, sepa_iban: person.sepa_iban,
        refund_iban: person.deregistration_refund_iban),
      bank_deviations: Wsjrdp2027::PersonalAccountBankDeviations.for_refund(account, person))
  end

  # The accounts named "TN <id>" and the ones linked to a person.
  def accounts
    @accounts ||= WsjrdpPersonalAccount.with_booking_summary
      .where("name ~ ? OR represented_person_id IS NOT NULL", NAME_SQL_PATTERN)
      .includes(:owner).order(:number).to_a
  end

  def people
    @people ||= Person.where(id: accounts.map { |account| account.represented_person_id || self.class.named_person_id(account.name) })
      .includes(:wsjrdp_deregistrations).index_by(&:id)
  end

  def moss_counts
    @moss_counts ||= MossTransaction.where(supplier_account_number: accounts.map(&:number))
      .group(:supplier_account_number).count
  end
end
