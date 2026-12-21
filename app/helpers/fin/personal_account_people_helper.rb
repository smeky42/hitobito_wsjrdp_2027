# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Fin::PersonalAccountPeopleHelper
  IBAN_SOURCE_LABELS = {sepa: "SEPA-Mandat", refund: "Abmeldung"}.freeze
  # How many bookings of each side a row's detail lists, newest first.
  DETAIL_BOOKINGS = 5
  BANK_DETAIL_FIELD_LABELS = {"account_holder" => "Kontoinhaber*in", "iban" => "IBAN", "bic" => "BIC",
                              "address" => "Adresse"}.freeze
  # What a changed field means for the person's SEPA mandate.
  BANK_DETAIL_MANDATE_NOTES = {
    "iban" => "Eine neue IBAN braucht ein neues SEPA-Mandat: neue Mandatsreferenz und Unterschrift der Kontoinhaber*in.",
    "account_holder" => "Eine neue Kontoinhaber*in braucht ein neues SEPA-Mandat mit ihrer Unterschrift."
  }.freeze

  def personal_account_people_table_columns
    cells = {
      "match" => ->(row) { personal_account_iban_match(row) },
      "account" => ->(row) { link_to(row.account.number, personal_account_page_path(row.account)) },
      "name" => ->(row) { row.account.name },
      "iban" => ->(row) { row.account.bank_details&.iban },
      "bank" => ->(row) { personal_account_bank_deviations(row) },
      "person" => ->(row) { personal_account_person(row.person) },
      "status" => ->(row) { fin_person_status(row.person) },
      "linked" => ->(row) { personal_account_linked_cell(row.account, link_authors) },
      "moss" => ->(row) { row.moss_count },
      "datev" => ->(row) { row.account.booking_count }
    }
    account = ->(row, keys) { personal_account_number_and_name(row.account, keys) }
    Fin::PersonalAccountPeopleColumns::COLUMNS.map do |col|
      col.to_table_column(cell: cells.fetch(col.key),
        merged_cell: (account if col.merge == Fin::PersonalAccountPeopleColumns::ACCOUNT))
    end
  end

  # Where the personal account's IBAN matches; where it differs, the person's
  # IBANs it was compared with in the tooltip.
  def personal_account_iban_match(row)
    if row.iban_match?
      tag.span(safe_join([icon(:check), " ", IBAN_SOURCE_LABELS.fetch(row.iban_source)]), class: "text-success")
    else
      person = row.person
      ibans = [person.sepa_iban, person.deregistration_refund_iban].compact_blank.uniq
      tag.span(safe_join([icon(:times), " weicht ab"]), class: "text-danger",
        title: "Bei der Person: #{ibans.join(", ").presence || "keine IBAN"}")
    end
  end

  # The shared cell of number and name: those of them that are shown.
  def personal_account_number_and_name(account, keys)
    safe_join([(link_to(account.number, personal_account_page_path(account)) if keys.include?("account")),
      (account.name if keys.include?("name"))].compact, " ")
  end

  # Each field whose value differs: the account's, then the refund account's.
  def personal_account_bank_deviations(row)
    values = Wsjrdp2027::PersonalAccountBankDeviations.actual(row.account)
    with_values = can?(:show_finance, row.person)
    lines = row.bank_deviations.map do |field, expected|
      label = tag.span(t("people.refund_creditor.#{field}"), class: "text-muted")
      next tag.div(label) unless with_values

      tag.div(title: "Kreditor weicht von den Bankdaten der Abmeldung ab; ohne festgehaltene Bankdaten von der Kontoverbindung der Person.") do
        safe_join([label, " ", values[field].presence || bank_detail_unset, " ≠ ", expected])
      end
    end
    safe_join(lines)
  end

  def bank_detail_unset = tag.span("nicht gesetzt", class: "text-muted fw-light")

  def bank_detail_field_label(field) = BANK_DETAIL_FIELD_LABELS.fetch(field.to_s)

  def bank_detail_mandate_note(field) = BANK_DETAIL_MANDATE_NOTES[field.to_s]

  def bank_detail_source_label(source, account, person)
    case source.to_s
    when "personal_account" then "Kreditor #{account.number}"
    when "person" then "Person #{person.id}"
    when "deregistration" then "Abmeldung #{person.deregistration&.number}"
    end
  end

  # The helpdesk tickets named in any deregistration of the person, each a link.
  def personal_account_deregistration_tickets(person)
    keys = person.wsjrdp_deregistrations.flat_map do |deregistration|
      deregistration.issue.to_s.scan(Wsjrdp2027::ContingentUnits::TICKET_KEY)
    end
    keys.uniq.map { |key| helpdesk_ticket_link(key, "Helpdesk-Ticket der Abmeldung") }
  end

  # The person with role and id muted before the name.
  def personal_account_person(person)
    prefix = content_tag(:span, "#{person.wsjrdp_role} #{person.id}", class: "text-muted fw-light")
    safe_join([prefix, fin_subject_link(person)], " ")
  end

  # When and by whom an account was linked, as far as its provenance says, and
  # the person its name names where that is another one.
  def personal_account_linked_cell(account, authors)
    meta = account.represented_person_link_meta.to_h
    date = meta["created_at"].presence && fin_date(Time.zone.parse(meta["created_at"]))
    author = authors[meta["author_id"]]
    other = personal_account_named_other(account)
    text = [date, author&.to_s].compact.join(" · ").presence || "–"
    safe_join([tag.span(text, class: "small text-muted", title: text),
      (tag.div(other, class: "small text-warning") if other)].compact)
  end

  # The person the account's name names, where it is another than the linked one.
  def personal_account_named_other(account)
    named_id = Fin::PersonalAccountPersonLinks.named_person_id(account.name)
    "Name nennt #{named_id}" if named_id && named_id != account.represented_person_id
  end

  def personal_account_moss_transactions(account)
    MossTransaction.where(supplier_account_number: account.number).order(booking_date: :desc, id: :desc)
      .limit(DETAIL_BOOKINGS)
  end

  def personal_account_datev_bookings(account)
    DatevBooking.where(account_number: account.number).or(DatevBooking.where(offsetting_account_number: account.number))
      .order(booking_date: :desc, id: :desc).limit(DETAIL_BOOKINGS)
  end

  # A booking's amount from the personal account's side, which may be either
  # of the two.
  def personal_account_datev_amount(booking, account)
    (booking.account_number == account.number) ? booking.signed_base_amount : booking.signed_offsetting_base_amount
  end
end
