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

  def personal_account_people_table_columns
    cells = {
      "match" => ->(row) { personal_account_iban_match(row) },
      "account" => ->(row) { link_to(row.account.number, personal_account_path(row.account.number)) },
      "name" => ->(row) { row.account.name },
      "iban" => ->(row) { row.account.iban },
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
    safe_join([(link_to(account.number, personal_account_path(account.number)) if keys.include?("account")),
      (account.name if keys.include?("name"))].compact, " ")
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
