# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# The model half of the Kreditoren detail (fin/personal_accounts/_detail): one
# formatter per field of a WsjrdpPersonalAccount that shows more than its stored
# value, found by the name rule of Fin::AttrFormatHelper
# (fin_format_wsjrdp_personal_account_<attr>), plus the raw helper for the DATEV
# code fields whose meaning is documented.
#
# The labels of the fields live in
# de.activerecord.attributes.wsjrdp_personal_account; a field without a formatter
# takes the finance type rules of Fin::AttrFormatHelper -- which is why the
# aliases (an array, joined) need none.
module Fin::PersonalAccountsHelper
  # DATEV "Adressattyp" (doc 1003221 field 7, there spelled "Adressatentyp") --
  # company vs. natural person, see doc/fin/personal_accounts.md.
  DATEV_ADDRESSEE_TYPES = {
    "0" => "keine Angabe",
    "1" => "natürliche Person",
    "2" => "Unternehmen"
  }.freeze

  # DATEV "Zahlungsträger" (field 136). A missing value means the same as "0",
  # but an entry the export left empty stays a blank raw entry.
  DATEV_PAYMENT_CARRIERS = {
    "0" => "per Stammdaten",
    "7" => "SEPA-Überweisung mit einer Rechnung",
    "8" => "SEPA-Überweisung mit mehreren Rechnungen",
    "9" => "keine Überweisungen, Schecks"
  }.freeze

  DATEV_BANK_KEY = /\A(IBAN|SWIFT|Bank|Länderkennzeichen|Kennz\. Hauptbankverb|Abw\. Kontoinhaber)/

  # A Kreditor's page: by number when the number fits a path segment as it is,
  # else by id; nil for an unsaved account whose number does not.
  def personal_account_page_path(account, **query)
    if account.number_in_url? then personal_account_path(account.number, **query)
    elsif account.persisted? then personal_account_by_id_path(account.id, **query)
    end
  end

  def edit_personal_account_page_path(account, **query)
    if account.number_in_url? then edit_personal_account_path(account.number, **query)
    elsif account.persisted? then edit_personal_account_by_id_path(account.id, **query)
    end
  end

  # Whether a booking on this account belongs to a unit's budget. The column is
  # NOT NULL, so the field always says ja or nein -- what the two accounts of a
  # BOOKING then make of it is DatevBooking's three-step rule.
  def fin_format_wsjrdp_personal_account_is_unit_budget(account)
    account_unit_budget_label(account.is_unit_budget)
  end

  def fin_format_wsjrdp_personal_account_aliases(account) = fin_account_aliases_value(account)

  # The address of the owner supplier on one line -- street, Adresszusatz,
  # post code and city, country. A missing part leaves no separator behind.
  def fin_format_wsjrdp_personal_account_moss_address(account)
    supplier = account.owner or return
    [supplier.street, supplier.address_second_line,
      [supplier.post_code, supplier.city].compact_blank.join(" "),
      supplier.country].compact_blank.join(", ").presence
  end

  def fin_format_wsjrdp_personal_account_name(account)
    fin_account_copyable(account.name, account.name)
  end

  # Grouped in blocks of four, the way an IBAN is read and dictated; copied
  # without the spaces.
  def fin_format_wsjrdp_personal_account_moss_iban(account)
    iban = account.owner&.iban.to_s.delete(" ")
    fin_account_copyable(iban.scan(/.{1,4}/).join(" "), iban) if iban.present?
  end

  def fin_format_wsjrdp_personal_account_moss_bic(account)
    bic = account.owner&.bic
    fin_account_copyable(bic, bic) if bic.present?
  end

  def fin_format_wsjrdp_personal_account_moss_account_holder_name(account) = account.owner&.account_holder_name

  def fin_format_wsjrdp_personal_account_moss_vat_id(account) = account.owner&.vat_id

  def fin_format_wsjrdp_personal_account_moss_payment_method(account) = account.owner&.default_payment_method

  def fin_format_wsjrdp_personal_account_moss_default_team(account)
    name = account.owner&.default_team_name
    fin_account_copyable(name, name) if name.present?
  end

  # The person search hitobito's forms offer: the name typed and found, the
  # person's id in the hidden field. An emptied name unlinks the person. Below
  # it, the person stored so far.
  def fin_personal_account_person_input(f, _row)
    stored = Person.find_by(id: f.object.represented_person_id_was)
    safe_join([f.hidden_field(:represented_person_id),
      text_field_tag(:represented_person_name, f.object.represented_person&.to_s,
        id: "#{f.object_name}_represented_person_name", class: "form-control form-control-sm",
        placeholder: t("global.search.placeholder_person"),
        data: {provide: "entity", id_field: "#{f.object_name}_represented_person_id",
               no_results_message: t("global.no_list_entries"), url: query_people_path}),
      (tag.div(safe_join(["Bisher verknüpft: ", assoc_link_with_newtab(stored)]), class: "form-text") if stored)].compact)
  end

  # The person this Kreditor stands for: a link to them, with the new-tab
  # companion icon of the finance rows.
  def fin_format_wsjrdp_personal_account_represented_person(account)
    person = account.represented_person
    person && assoc_link_with_newtab(person)
  end

  # The defaults of the owner supplier as the numbers their Moss records own,
  # with the name, linked to their page.
  def fin_format_wsjrdp_personal_account_moss_default_ledger_account(account)
    number = account.owner&.default_ledger_account_number
    number.presence && fin_dimension_link(number, datev_code_cell(number, datev_account_names),
      ledger_account_path(number))
  end

  def fin_format_wsjrdp_personal_account_moss_default_cost_center(account)
    number = account.owner&.default_cost_center_number
    number.presence && fin_dimension_link(number, datev_cost_center_cell(number), cost_center_path(number))
  end

  def fin_format_wsjrdp_personal_account_moss_default_sphere(account)
    number = account.owner&.default_sphere_number
    number.presence && fin_account_copyable(number, number)
  end

  # The keys of the DATEV bank slots, stored only and not shown.
  def fin_personal_account_datev_bank_keys(account)
    account.other_datev_columns.to_h.keys.grep(DATEV_BANK_KEY)
  end

  # The DATEV code fields of a Kreditor whose meaning is documented
  # (doc/fin/personal_accounts.md): the code, followed by what it stands for. A
  # code outside the table -- and every other raw entry, the Moss block
  # included -- keeps the default raw formatting.
  def fin_raw_format_other_wsjrdp_personal_account(account, key, ctx)
    return nil unless ctx.raw_source == :other_datev_columns

    case key
    when "Adressattyp" then datev_code_with_meaning(account, key, DATEV_ADDRESSEE_TYPES)
    when "Zahlungsträger" then datev_code_with_meaning(account, key, DATEV_PAYMENT_CARRIERS)
    end
  end

  private

  def fin_dimension_link(code, shown, path)
    fin_account_copyable(safe_join([link_to(shown, path), wsjrdp_newtab_link(path)]), code)
  end

  def datev_code_with_meaning(account, key, meanings)
    code = account.other_datev_columns[key].to_s
    meaning = meanings[code]
    meaning && "#{code} #{meaning}"
  end
end
