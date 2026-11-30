# frozen_string_literal: true

#  Copyright (c) 2025, 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027::PeopleHelper
  include ContractHelper

  # One person in the person lists of a person's page -- the household
  # (Wsjrdp2027::HouseholdAsideMemberComponent) and the other family members:
  # the contingent role, muted, the short name with the nickname
  # (short_full_name_with_nickname) in bold -- linked where the viewer
  # may see that person -- and, for family, how they are related (muted,
  # light). The role a little smaller; a little room between the parts.
  def wsjrdp_person_list_entry(person, relation: nil)
    # Bootstrap 5.2 of the core has no column-gap utility; margins space the
    # parts instead.
    parts = [
      content_tag(:span, person.wsjrdp_role, class: "small text-muted me-2"),
      content_tag(:strong, link_to_if(can?(:show, person), person.short_full_name_with_nickname, person,
        data: {turbo_frame: "_top"})),
      (content_tag(:span, relation, class: "text-muted fw-light ms-2") if relation)
    ]
    content_tag(:span, safe_join(parts.compact))
  end

  # The household as chips under the contact data, as the core does
  # (PeopleHelper#render_household), each with the contingent role before the
  # name (short_full_name_with_nickname): muted and a little smaller.
  def wsjrdp_render_household(person)
    safe_join(person.household_people.map do |member|
      content_tag(:li, class: "chip") do
        name = link_to_if(can?(:show, member), member.short_full_name_with_nickname, member)
        safe_join([content_tag(:span, member.wsjrdp_role, class: "small text-muted me-1"), name])
      end
    end, "\n")
  end

  # The other family members as chips under the household chips, laid out the
  # same way, with how they are related behind the name (muted, light).
  def wsjrdp_render_family_chips(person)
    safe_join(wsjrdp_sorted_family_links(person).map do |link|
      other = link.other
      content_tag(:li, class: "chip") do
        safe_join([content_tag(:span, other.wsjrdp_role, class: "small text-muted me-1"),
          link_to_if(can?(:show, other), other.short_full_name_with_nickname, other),
          content_tag(:span, link.relation_label, class: "text-muted fw-light ms-1")])
      end
    end, "\n")
  end

  # Whether the viewer may change or remove a family link in the form: a new
  # one, or one to a person the viewer may see. The controllers drop the
  # others from the params (Wsjrdp2027::Concerns::FamilyMembersParams).
  def wsjrdp_family_link_editable?(link)
    link.nil? || link.new_record? || link.other.nil? || can?(:show, link.other)
  end

  # The question before a saved family link is removed in the form: who is
  # what for whom, both ways where the inverse link exists -- both go when
  # the form is saved. Nil for a row not saved yet (nothing to confirm).
  def wsjrdp_family_remove_question(link)
    return nil unless link&.persisted? && link.other && link.person

    person = link.person.short_full_name_with_nickname
    other = link.other.short_full_name_with_nickname
    lines = ["Familienbeziehung entfernen?", "", "#{other} ist #{link.relation_label} von #{person}."]
    inverse = link.inverse_link
    lines << "#{person} ist #{inverse.relation_label} von #{other}." if inverse
    lines << ""
    lines << (inverse ? "Beide Richtungen werden beim Speichern gelöscht." : "Sie wird beim Speichern gelöscht.")
    lines.join("\n")
  end

  # Parents first, then partners, siblings, children, other relatives.
  WSJRDP_FAMILY_ORDER = %w[parent spouse partner sibling child relative].freeze

  # The other members of a person's family as rows of a table, the way the
  # core lists the household. The core's render_family would list the
  # FamilyMember links themselves instead of the other person (and is used
  # nowhere).
  def wsjrdp_render_family(person)
    safe_join(wsjrdp_sorted_family_links(person).map { |link| wsjrdp_family_row(link) }, "\n")
  end

  def wsjrdp_sorted_family_links(person)
    person.family_members.select(&:other).sort_by do |link|
      [WSJRDP_FAMILY_ORDER.index(link.kind.to_s) || WSJRDP_FAMILY_ORDER.size, link.other.short_full_name_with_nickname]
    end
  end

  def wsjrdp_family_row(link)
    content_tag(:tr) do
      content_tag(:td) { wsjrdp_person_list_entry(link.other, relation: link.relation_label) }
    end
  end

  def person_accounting_path_with_group(group, *args)
    person_accounting_path(args[0], args[-1])
  end

  def status_person_path_with_group(group, *args)
    status_person_path(args[0])
  end

  # Where a person's pages without a group live (/people/:id/...): the group
  # sheet marks its Personen tab there (Wsjrdp2027::Sheet::Group).
  def person_pages_without_group_path(*) = "/people/"

  # The status tab: the short URL in the person's primary group (or without
  # one), the group's own URL in any other group -- as person_page_path.
  def status_tab_path(group, *args) = status_page_path(group, args[0])

  # Where the person's pages start (other_than_primary_group?): /people/:id
  # or /groups/:group_id/people/:id -- for the links the status page builds
  # by hand (documents, review buttons).
  def person_base_path(group, person)
    if other_than_primary_group?(group, person)
      "/groups/#{group.id}/people/#{person.id}"
    else
      "/people/#{person.id}"
    end
  end

  # The status page (or its edit form, edit: true) by the same rule; also
  # where the form posts to and the actions return to.
  def status_page_path(group, person, edit: false)
    if other_than_primary_group?(group, person)
      edit ? status_edit_group_person_path(group, person) : status_group_person_path(group, person)
    else
      edit ? status_edit_person_path(person) : status_person_path(person)
    end
  end

  # The medical page (or its edit form) by the same rule, and its tab.
  def medical_page_path(group, person, edit: false)
    if other_than_primary_group?(group, person)
      edit ? medical_edit_group_person_path(group, person) : medical_group_person_path(group, person)
    else
      edit ? medical_edit_person_path(person) : medical_person_path(person)
    end
  end

  def medical_tab_path(group, *args) = medical_page_path(group, args[0])

  def medical_person_path_with_group(group, *args) = medical_person_path(args[0])

  # The Zusatzdaten page (or its edit form) by the same rule, and its tab.
  def jamboree_data_page_path(group, person, edit: false)
    if other_than_primary_group?(group, person)
      edit ? jamboree_data_edit_group_person_path(group, person) : jamboree_data_group_person_path(group, person)
    else
      edit ? jamboree_data_edit_person_path(person) : jamboree_data_person_path(person)
    end
  end

  def jamboree_data_tab_path(group, *args) = jamboree_data_page_path(group, args[0])

  def jamboree_data_person_path_with_group(group, *args) = jamboree_data_person_path(args[0])

  # The print, upload, unit, history, log and security pages by the same
  # rule: page is the first part of their route names (print_person_path,
  # print_group_person_path).
  def person_subpage_path(page, group, person, options = {})
    if other_than_primary_group?(group, person)
      send(:"#{page}_group_person_path", group, person, options)
    else
      send(:"#{page}_person_path", person, options)
    end
  end

  # Their tabs, and the short URLs as the tabs' alt paths.
  def print_tab_path(group, *args) = person_subpage_path(:print, group, args[0])

  def print_person_path_with_group(group, *args) = print_person_path(args[0])

  def upload_tab_path(group, *args) = person_subpage_path(:upload, group, args[0])

  def upload_person_path_with_group(group, *args) = upload_person_path(args[0])

  def unit_tab_path(group, *args) = person_subpage_path(:unit, group, args[0])

  def unit_person_path_with_group(group, *args) = unit_person_path(args[0])

  def history_tab_path(group, *args) = person_subpage_path(:history, group, args[0])

  def history_person_path_with_group(group, *args) = history_person_path(args[0])

  def log_tab_path(group, *args) = person_subpage_path(:log, group, args[0])

  def log_person_path_with_group(group, *args) = log_person_path(args[0])

  def security_tools_tab_path(group, *args) = person_subpage_path(:security_tools, group, args[0])

  def security_tools_person_path_with_group(group, *args) = security_tools_person_path(args[0])

  # The page "Hauptgruppe/Rolle wechseln" by the same rule.
  def primary_role_page_path(group, person)
    other_than_primary_group?(group, person) ? status_primary_role_group_person_path(group, person) : status_primary_role_person_path(person)
  end

  def person_fee_path_with_group(group, *args) = person_page_path(:fee, group, *args)

  def person_finance_path_with_group(group, *args) = person_page_path(:finance, group, *args)

  def person_spend_path_with_group(group, *args) = person_page_path(:spend, group, *args)

  def person_deregistration_path_with_group(group, *args) = person_page_path(:deregistration, group, *args)

  # A finance page of the person (fee, finance, spend, deregistration) as the
  # tabs link it: without a group in the person's primary group
  # (/people/:id/fee), in the group's URL in any other group
  # (/groups/:group_id/people/:id/fee), as the status tab does.
  def person_page_path(page, group, person, *rest)
    options = rest.last.is_a?(Hash) ? rest.last : {}
    if other_than_primary_group?(group, person)
      send(:"#{page}_group_person_path", group, person, options)
    else
      send(:"person_#{page}_path", person, options)
    end
  end

  # The rule of the person's links: the short URL (/people/:id/...) in the
  # primary group or without one, the group's URL in any other group.
  def other_than_primary_group?(group, person)
    person.primary_group_id.present? && group.present? && group.id != person.primary_group_id
  end

  # The chosen medical equipment by its labels (Zusatzdaten).
  def format_person_medical_equipment_needs(person)
    person.medical_equipment_needs_labels.join(", ")
  end

  # The choices of the inline radio buttons of a boolean: Ja/Nein
  def yes_no_options = {true => t("people.additional_info_fields.answer_yes"), false => t("people.additional_info_fields.answer_no")}

  def comfort_options = {true => t("people.jamboree_data.comfortable"), false => t("people.jamboree_data.uncomfortable")}

  def sleeve_options = {true => t("people.additional_info_fields.long_sleeve"), false => t("people.additional_info_fields.short_sleeve")}

  def format_person_uniform_long_sleeve(person)
    format_choice_or_not_chosen(sleeve_options, person.uniform_long_sleeve, :not_chosen_long_sleeve)
  end

  def format_person_uniform_order(person)
    format_choice_or_not_chosen(yes_no_options, person.uniform_order, :not_chosen_yes)
  end

  def format_choice_or_not_chosen(options, value, not_chosen_key)
    return options[value] unless value.nil?

    content_tag(:span, t("people.additional_info_fields.#{not_chosen_key}"), class: "text-muted fw-light")
  end

  # The visa choices by their labels, "nicht gewählt" without one.
  %i[visa_gender_as_in_travel_document visa_civil_status visa_current_student_status
    visa_family_eu_citizen_relationship visa_family_eu_citizen_relation].each do |attr|
    define_method(:"format_person_#{attr}") do |person|
      person.public_send(attr).present? ? person.public_send(:"#{attr}_label") : not_chosen_tag
    end
  end

  # Ja or Nein, "nicht gewählt" while unanswered.
  %i[visa_residence_other_than_nationality visa_fingerprints_collected].each do |attr|
    define_method(:"format_person_#{attr}") do |person|
      person.public_send(attr).nil? ? not_chosen_tag : yes_no_options[person.public_send(attr)]
    end
  end

  Wsjrdp2027::Person::JamboreeData::COMFORT_ATTRS.each do |attr|
    define_method(:"format_person_#{attr}") do |person|
      comfort_options[person.public_send(attr)]
    end
  end

  # "Deutschland (DE), Vereinigtes Königreich (GB)"; an entry that is no code
  # as it is.
  def format_person_passport_nationality(person) = format_countries(person.passport_nationality)

  # "Deutschland (DE)" for the countries of "Daten für den Veranstalter".
  Wsjrdp2027::Person::JamboreeData::COUNTRY_ATTRS.each do |attr|
    define_method(:"format_person_#{attr}") { |person| Wsjrdp::CountryLookup.display_name(person.public_send(attr)) }
  end

  Wsjrdp2027::Person::JamboreeData::COUNTRIES_ATTRS.each do |attr|
    define_method(:"format_person_#{attr}") { |person| format_countries(person.public_send(attr)) }
  end

  def format_countries(list)
    Wsjrdp::CountryLookup.split(list).map { |entry| Wsjrdp::CountryLookup.display_name(entry) }.join(", ")
  end

  def not_chosen_tag = content_tag(:span, t("people.jamboree_data.not_chosen"), class: "text-muted fw-light")

  def format_person_shirt_size(person) = format_size_or_not_chosen(person.shirt_size)

  def format_person_uniform_size(person) = format_size_or_not_chosen(person.uniform_size)

  # A size, or "nicht gewählt" without one. The placeholder text stands for
  # no size too: the size selects once saved it as a value.
  def format_size_or_not_chosen(size)
    if size.blank? || size == t("people.additional_info_fields.size_placeholder")
      content_tag(:span, t("people.additional_info_fields.size_not_chosen"), class: "text-muted fw-light")
    else
      size
    end
  end

  # The contract in colour (Fin::PersonStatusHelper::CONTRACT_CLASSES, none
  # grey; the page renders fin/_person_status_styles): in a word in the
  # person's aside, with its date on the status page.
  def format_person_contract_status(person)
    person_contract_status_tag(person, Settings.contract_status[person.contract_status].presence ||
      person.contract_status)
  end

  def format_person_contract_status_display(person)
    person_contract_status_tag(person, person.contract_status_display)
  end

  def person_contract_status_tag(person, text)
    tag.span(text, class: Fin::PersonStatusHelper::CONTRACT_CLASSES.fetch(person.contract_status.to_s, "text-muted"))
  end

  def format_person_sepa_mail(person)
    format_email_or_nil(person.sepa_mail)
  end

  # What the bank account takes over from the participant
  # (people/_copy_from_participant): the address as one line, or the mail.
  def participant_copy_value(person, kind)
    case kind.to_sym
    when :email then person.email.to_s
    when :address
      [[person.street, person.housenumber].compact_blank.join(" "),
        [person.zip_code, person.town].compact_blank.join(" ")].compact_blank.join(", ")
    end
  end

  # The rows of the person's bank account; with copyable, each value but the
  # mandate date has the icon that copies it, the IBAN without its spaces.
  def sepa_account_rows(person, copyable: false)
    attrs = %i[sepa_name sepa_address sepa_mail sepa_iban sepa_bic sepa_mandate_id]
    rows = attrs.map do |attr|
      next labeled_attr(person, attr) unless copyable

      value = (attr == :sepa_iban) ? Wsjrdp2027::SepaAccount.iban(person) : person.public_send(attr)
      wsjrdp_labeled_copyable_attr(person, attr, value)
    end
    rows << labeled_attr(person, :sepa_mandate_date)
  end

  # A mail to the finance team (Settings.email.finance) asking to
  # change the person's bank account.
  def sepa_account_change_mail_to(person)
    body = [
      "Hallo,", "",
      "ich möchte die Kontoverbindung ändern.",
      *sepa_account_change_announced_lines(person),
      "",
      "Neue Kontoverbindung:",
      "",
      "Kontoinhaber*in: #{person.sepa_name}",
      "Adresse: #{person.sepa_address}",
      "IBAN: #{person.sepa_iban}",
      "BIC: #{person.sepa_bic}",
      "Mailadresse: #{person.sepa_mail}",
      "",
      "Viele Grüße",
      ""
    ].join("\r\n")
    mail_to(Settings.email.finance, subject: "Änderung Kontoverbindung #{person.role_id_name}", body: body,
      class: "sepa-account-change") do
      safe_join([icon(:envelope), " ", t("people.sepa_account.change_request")])
    end
  end

  # Helper for sepa_account_change_mail_to to describe the "open"
  # pre-notified direct debit collections.
  def sepa_account_change_announced_lines(person)
    announced = person.direct_debit_pre_notifications.where(payment_status: "pre_notified")
    return [] if announced.empty?

    [
      "Bitte die Kontoverbindung auch für den bereits angekündigten Lastschrifteinzug anpassen:", "",
      *announced.map do |debit|
        "  Einzug zum #{I18n.l(debit.collection_date)} über " \
          "#{format_cents_de(debit.amount_cents, zero_cents: ",00", space: " ")}: " \
          "#{debit.description}\r\n" \
        "    (bisher IBAN #{debit.dbtr_iban})"
      end
    ]
  end

  def format_person_additional_contact_email_a(person)
    format_email_or_nil(person.additional_contact_email_a)
  end

  def format_person_additional_contact_email_b(person)
    format_email_or_nil(person.additional_contact_email_b)
  end

  def format_person_wsjrdp_email(person)
    format_email_or_nil(person.wsjrdp_email)
  end

  def format_person_moss_email(person)
    format_email_or_nil(person.moss_email)
  end

  def format_person_moss_invited_at(person)
    l(person.moss_invited_at)
  end

  def format_person_is_preallocated_ist(person)
    person.is_preallocated_ist ? t(:"global.yes") : t(:"global.no")
  end

  def format_person_wsj_role(person)
    if (role = person.wsj_role).present?
      role
    else
      person.short_payment_role
    end
  end

  def format_person_buddy_id(person)
    if person.buddy_id.present?
      "#{person.buddy_id}-#{person.id}"
    else
      content_tag(:span, "Nicht gesetzt", class: "muted fw-light")
    end
  end

  def format_person_unit_code(person)
    make_unit_code_display(person.unit_code, not_set_text: "Nicht gesetzt", search_link: true)
  end

  def format_person_cluster_code(person)
    make_unit_code_display(person.cluster_code, not_set_text: "Nicht gesetzt", attribute: :cluster_code, search_link: true)
  end

  def format_person_status(person)
    Settings.status[person.status].presence || person.status
  end

  def format_person_sepa_status(person)
    Settings.sepa_status[person.sepa_status].presence || person.sepa_status
  end

  # An absent value means a withdrawal, so the page never shows an empty "Art".
  def format_person_deregistration_kind(person)
    I18n.t("people.deregistration_kinds.#{person.deregistration_kind_or_default}")
  end

  def deregistration_kind_options
    Person::DEREGISTRATION_KINDS.map { |kind| [kind, I18n.t("people.deregistration_kinds.#{kind}")] }
  end

  def format_person_deregistration_issue(person)
    auto_link_escaped_multiline(person.deregistration_issue) if person.deregistration_issue.present?
  end

  def format_person_late_confirmation_issue(person)
    auto_link_escaped_multiline(person.late_confirmation_issue) if person.late_confirmation_issue.present?
  end

  def format_person_debit_return_issue(person)
    auto_link_escaped_multiline(person.debit_return_issue) if person.debit_return_issue.present?
  end

  # The record keeps the day as a Date of its own, not as a typed column, so
  # the list is told how to write it.
  def format_person_deregistration_reply_due_date(person)
    date = person.deregistration_reply_due_date
    l(date) if date
  end

  def format_person_deregistration_contractual_compensation_cents(person)
    format_cents_de(person.deregistration_contractual_compensation_cents, zero_cents: "")
  end

  # Which day the bracket was read for, said out loud: without a request date
  # the share follows the calendar, so the amount above changes from one day to
  # the next and the page has to say why.
  def deregistration_compensation_date_hint(person)
    date = l(person.deregistration_compensation_date)
    if person.deregistration_requested_date.present?
      "Berechnet zum #{date} (#{person.deregistration_requested_date_label})."
    else
      "Berechnet zum #{date} (heute)"
    end
  end

  # Why the Abmelde-Formular button is greyed out, one sentence per reason --
  # the same words next to the button, in its tooltip and in the flash a
  # request typed in by hand comes back with.
  def deregistration_form_unavailable_text(form)
    form.unavailable_reasons
      .map { |reason| t("people.deregistration_form.reasons.#{reason}") }
      .join(" ")
  end

  def format_person_deregistration_actual_compensation_cents(person)
    cents = person.deregistration_actual_compensation_cents
    if cents.present?
      eur = format_cents_de(person.deregistration_actual_compensation_cents, zero_cents: "")
      "#{eur} (Eingetragener Vorschlag)"
    else
      eur = format_cents_de(person.deregistration_contractual_compensation_cents, zero_cents: "")
      "#{eur} (nach Teilnahme- und Reisebedingungen)"
    end
  end

  # The sum behind what comes back or is still owed, in one muted line: paid
  # minus Einbehalt for a refund, Einbehalt minus paid for a claim. The
  # Einbehalt is a plain amount here; the rows above say where it comes from.
  def deregistration_settlement_formula(person)
    compensation_cents = person.deregistration_actual_compensation_cents ||
      person.deregistration_contractual_compensation_cents
    paid = "#{format_person_amount_paid_cents(person)} (bezahlt)"
    compensation = "#{format_cents_de(compensation_cents, zero_cents: "")} (Einbehalt)"
    if person.deregistration_open_cents > 0
      "= #{compensation} − #{paid}"
    else
      "= #{paid} − #{compensation}"
    end
  end

  # One line for the Status page; nil while nothing is entered.
  def deregistration_status_details(person)
    parts = []
    parts << format_person_deregistration_issue(person) if person.deregistration_issue.present?
    if person.deregistration_requested_date
      parts << "#{person.deregistration_requested_date_label} #{l(person.deregistration_requested_date)}"
    end
    if person.deregistration_effective_date && person.deregistration_effective_date != person.deregistration_requested_date
      parts << "#{Person.human_attribute_name(:deregistration_effective_date)} " \
               "#{l(person.deregistration_effective_date)}"
    end
    settlement = deregistration_status_settlement(person)
    parts << settlement if settlement
    return nil if parts.empty?

    safe_join(parts, " · ")
  end

  # The compensation with the refund or claim it leaves; nil while no
  # compensation is entered.
  def deregistration_status_settlement(person)
    compensation_cents = person.deregistration_actual_compensation_cents
    return nil if compensation_cents.nil?

    compensation = "#{t("people.deregistration_summary.compensation")} #{format_cents_de(compensation_cents, zero_cents: "")}"
    settlement = if person.deregistration_open_cents > 0
      "#{t("people.deregistration_summary.claim")} #{format_person_deregistration_open_cents(person)}"
    else
      "#{t("people.deregistration_summary.refund")} #{format_person_deregistration_refund_cents(person)}"
    end
    "#{compensation} · #{settlement}"
  end

  # What the Abmelde-Formular will say, in the one line above its preview: who
  # signs it, the days that are written down -- the day the withdrawal was
  # declared (named after the kind) and the day it takes effect, each only
  # where it is stored -- and whether it names the compensation of section 7.2
  # T&R; led by the day it was made, once it is.
  def deregistration_form_facts(form)
    person = form.person
    compensation = form.show_contractual_compensation? ? "compensation_named" : "compensation_not_named"
    [
      (t("people.deregistration_form.created_on", date: l(form.created_on)) if form.created?),
      "#{t("people.deregistration_documents.signatures")}: #{form.contract_names.join(", ")}",
      deregistration_date_fact(person.deregistration_requested_date_label, person.deregistration_requested_date),
      deregistration_date_fact(Person.human_attribute_name(:deregistration_effective_date),
        person.deregistration_effective_date),
      t("people.deregistration_documents.#{compensation}")
    ].compact_blank.join(" · ")
  end

  # "Rücktritt erklärt am 12.11.2026"; nothing for a day not written down.
  def deregistration_date_fact(label, date) = date && "#{label} #{l(date)}"

  # Addresses of the form's mail (Wsjrdp2027::DeregistrationMailRecipients) as
  # mailto links, comma-separated; for none a muted en dash, or `none`.
  def deregistration_mail_addresses(addresses, none: "–")
    list = Array(addresses).compact_blank
    return content_tag(:span, none, class: "muted") if list.empty?

    safe_join(list.map { |address| mail_to(address, address) }, ", ")
  end

  # Where the Bcc's unit addresses come from: "aus Unit K1", "aus Unit K1
  # (letzte Unit)", "aus Hauptgruppe … (keine Unit)"; nil for a role that
  # takes none.
  def deregistration_bcc_source(recipients)
    group = recipients.unit_group
    return nil unless group

    t("people.deregistration_form_mailing.unit_source.#{recipients.unit_source}",
      name: recipients.group_name(group))
  end

  # The current deregistration's documents around the form, one line each
  # (Wsjrdp2027::DeregistrationFormDocument.documents_of): the PDF and the
  # mails it went out with. A document whose entry the login user may see
  # shows its file name linked to its page; a mail is listed for everybody
  # who sees this page, with a button that downloads the EML.
  def deregistration_form_document_lines(person)
    Wsjrdp2027::DeregistrationFormDocument.documents_of(person).filter_map do |document|
      mail = document.secondary_key != Wsjrdp2027::DeregistrationFormDocument::SECONDARY_KEY
      visible = can?(:show, document)
      next unless visible || mail

      deregistration_form_document_line(person, document, mail: mail, visible: visible)
    end
  end

  def deregistration_form_document_line(person, document, mail:, visible:)
    scope = "people.deregistration_form_mailing"
    label = mail ? t("#{scope}.document_form_mail", number: document.secondary_key_number) : t("#{scope}.document_form")
    name = if visible
      link_to(document.filename, document_management_document_path(document),
        title: t("#{scope}.document_details", id: document.id), data: {turbo_frame: "_top"})
    else
      document.filename
    end
    facts = content_tag(:span, "#{label} · #{l(document.created_at, format: "%d.%m.%Y %H:%M")}",
      class: "deregistration-form-document-kind muted small")
    download = if mail
      link_to(mail_file_person_deregistration_path(person, document_id: document.id),
        class: "btn btn-sm btn-outline-primary ms-2", data: {turbo: false}) do
        safe_join([icon(:download), t("#{scope}.download_eml")], " ")
      end
    end
    content_tag(:div, class: "deregistration-form-document mb-2", id: "deregistration_form_document_#{document.id}") do
      safe_join([content_tag(:div, name), content_tag(:div, safe_join([facts, download].compact),
        class: "d-flex flex-wrap align-items-center")])
    end
  end

  # One line per mail the form went out with, oldest first: the day -- the
  # recipients stand in the rows above --, and a mail that carried a form
  # discarded since says so.
  def deregistration_form_mailing_lines(person)
    created = person.deregistration_form_created_date&.iso8601
    person.deregistration_form_mailings.map do |mailing|
      sent_at = deregistration_mailing_time(mailing)
      line = t("people.deregistration_form_mailing.sent", date: sent_at ? l(sent_at.to_date) : "–")
      line += t("people.deregistration_form_mailing.discarded_form") if mailing["form_created_date"] != created
      line
    end
  end

  # The mails whose sending also moves the row on: the step it reaches with
  # the mail is the mail's own line, so the step's event has none.
  DEREGISTRATION_MAIL_ACTIONS = %w[form_sent confirmation_sent].freeze
  # What a step's event changes along with it and the step already says: the
  # data the made form fixed (or a discard cleared) and the time it went out.
  DEREGISTRATION_STEP_IMPLIED = %w[status form_snapshot form_sent_at].freeze

  # One entry per event of the person's deregistrations, newest first: the
  # line -- when, which row, what (the step reached, the mail sent, a change)
  # and who -- and the values it changed, one line each
  # (Wsjrdp2027::DeregistrationWording.row_change_lines). A step reached by
  # sending a mail is told by the mail's line alone.
  def deregistration_history_entries(person)
    events = person.wsjrdp_deregistrations.flat_map do |row|
      deregistration_history_shown(row.events.sort_by(&:id)).map { |event| [row, event] }
    end
    events.sort_by { |_row, event| [event.occurred_at, event.id] }.reverse.map do |row, event|
      line = t("people.deregistration.history_line", time: l(event.occurred_at, format: :short),
        number: row.number, what: deregistration_history_what(event),
        by: (actor = event.actor) ? t("people.deregistration.history_by", actor: actor.to_s) : "")
      {line: line, details: deregistration_history_details(event)}
    end
  end

  # A row's events (by id) without the step a mail moved the row on to: the
  # status event written right after the mail's event, in the same
  # recording (DeregistrationFormSent#recorded!). A step reached otherwise
  # keeps its line.
  def deregistration_history_shown(events)
    events.each_with_index.reject do |event, index|
      before = index.positive? ? events[index - 1] : nil
      event.event == "update" && DEREGISTRATION_MAIL_ACTIONS.include?(event.action) &&
        before&.event == "notify" && before.action == event.action
    end.map(&:first)
  end

  # The values an event changed; a mail's event holds none, a step's leaves
  # out what the step says.
  def deregistration_history_details(event)
    return [] if event.event == "notify"

    except = (event.to_status.present? && event.event == "update") ? DEREGISTRATION_STEP_IMPLIED : []
    Wsjrdp2027::DeregistrationWording.row_change_lines(event.field_changes, except: except,
      eur: ->(value) { format_eur_de(value) })
  end

  def deregistration_history_what(event)
    if event.event == "notify" && %w[form_sent confirmation_sent].include?(event.action)
      info = event.additional_info.to_h
      t("people.deregistration.history_#{event.action}",
        addresses: (Array(info["email_to"]) + Array(info["email_cc"])).join(", "))
    elsif event.to_status.present?
      t("people.deregistration_statuses.#{event.to_status}", default: event.to_status)
    elsif event.event == "create"
      t("people.deregistration.history_created")
    elsif event.field_changes.to_h.keys == ["sent_form_document_id"]
      t("people.deregistration.history_form_stored")
    else
      t("people.deregistration.history_updated")
    end
  end

  # When a recorded mail went out; nil for a time that does not read.
  def deregistration_mailing_time(mailing)
    Time.zone.iso8601(mailing["email_sent_at"].to_s)
  rescue ArgumentError
    nil
  end

  # What the Moss receipt will say, in the one line above its preview: the amount
  # it pays back, the booking text Moss files it under, whether the explanation
  # paragraph is printed, and that a text of its own stands above it.
  def deregistration_receipt_facts(receipt)
    explanation = receipt.show_explanation? ? "explanation_printed" : "explanation_not_printed"
    facts = []
    if receipt.created?
      facts << t("people.refund_receipt.created_on_by", date: l(receipt.created_on), name: receipt.generated_by_name)
    end
    facts += [receipt.amount_text, receipt.booking_text,
      t("people.deregistration_documents.#{explanation}")]
    facts << t("people.deregistration_documents.with_text") if receipt.greeting.present?
    facts.compact_blank.join(" · ")
  end

  # What one of the two document flags says on the read-only page.
  def deregistration_flag_text(shown)
    t("people.deregistration_form.#{shown ? "show" : "hide"}")
  end

  def format_person_deregistration_refund_cents(person)
    format_cents_de(person.deregistration_refund_cents, zero_cents: "")
  end

  def format_person_deregistration_open_cents(person)
    format_cents_de(person.deregistration_open_cents, zero_cents: "")
  end

  def format_person_amount_paid_cents(person)
    format_cents_de(person.amount_paid_cents, zero_cents: "")
  end

  def format_person_diet(person)
    Settings.diets[person.diet].presence || person.diet
  end

  private

  def format_email_or_nil(email_addr)
    mail_to(email_addr, email_addr) if email_addr.present?
  end
end
