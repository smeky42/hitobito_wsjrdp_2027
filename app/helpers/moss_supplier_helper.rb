# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module MossSupplierHelper
  # The pauses between the page's reads while Moss gives the creditor
  # number; the last one repeats. After PAGE_WAIT seconds a job takes over.
  PAGE_PAUSES = [1, 2, 3, 5, 8].freeze
  PAGE_WAIT = 60

  # Seconds until the page reads again; nil once it has waited long enough.
  def moss_supplier_poll_in(record)
    content = record.content
    return if Time.current - Time.zone.parse(content["started_at"]) > PAGE_WAIT

    PAGE_PAUSES[content["attempts"].to_i - 1] || PAGE_PAUSES.last
  end

  # Where the background job stands, for a line on the page; nil without one.
  def moss_supplier_background_text(content)
    background = content["background"] or return
    if background["given_up_at"]
      "Der Hintergrund-Job hat aufgegeben; der nächste Stammdaten-Sync verknüpft den Kreditor, sobald er eine Nummer hat."
    elsif background["next_at"]
      "Hitobito fragt im Hintergrund weiter, nächster Versuch #{l(Time.zone.parse(background["next_at"]), format: :short)}."
    end
  end

  # Where several personal accounts fit an attempt, the hint names them and
  # links the reconciliation page.
  def moss_supplier_hint(content)
    hint = content["hint"] or return
    tag.div(class: "small text-warning") do
      safe_join([hint, " ", link_to("Abstimmung › Kreditoren ↔ Personen", reconciliation_personal_account_people_path)])
    end
  end

  def moss_supplier_open_record(person)
    Wsjrdp2027::MossWriteRecord.open_for(person, Wsjrdp2027::MossSupplierCreation::ACTION)
  end

  # Where the form opens: in place of the bank account buttons on the Beitrag
  # page, in the creditor section on the Abmeldung page.
  def moss_supplier_target_id(person, origin)
    (origin == "deregistration") ? "moss_supplier_area_#{person.id}" : bank_account_actions_id(person)
  end

  # Links to the personal accounts that stand for the person; nil where there is none.
  def person_personal_account_links(person, accounts = WsjrdpPersonalAccount.representing(person))
    links = accounts.map do |account|
      link_to(account.to_s, personal_account_page_path(account))
    end
    safe_join(links, ", ").presence
  end

  # A warning for each personal account whose bank details differ from the
  # refund account, with its values, and a hint for each one without a
  # usable Moss supplier; nil where all match.
  def personal_account_bank_warnings(person, accounts)
    stored = Wsjrdp2027::DeregistrationSnapshot.for(person).refund_stored?
    reference = stored ? "den Bankdaten der Abmeldung" : "der Kontoverbindung der Person"
    warnings = accounts.filter_map do |account|
      next personal_account_without_supplier_hint(account, "small") unless account.usable_supplier?

      fields = Wsjrdp2027::PersonalAccountBankDeviations.for_refund(account, person).keys
      next if fields.empty?

      values = Wsjrdp2027::PersonalAccountBankDeviations.actual(account)
      details = fields.map { |field| "#{t("people.refund_creditor.#{field}")}: #{values[field].presence || "nicht gesetzt"}" }
      tag.div(class: "small text-warning") do
        safe_join([icon(:"exclamation-triangle"), " Kreditor #{account.number} weicht von #{reference} ab: ",
          details.join(" · ")])
      end
    end
    safe_join(warnings).presence
  end

  def moss_supplier_creatable?(person)
    can?(:create, WsjrdpPersonalAccount) && can?(:update_finance, person)
  end

  def moss_supplier_open_link(person, origin, text, **options)
    link_to(new_person_moss_supplier_path(person, origin: origin), data: {turbo_stream: true}, **options) do
      safe_join([icon(:plus), " ", text])
    end
  end

  # What a creditor value shows where Moss gave none.
  def moss_supplier_unknown = tag.span("nicht bekannt", class: "text-muted fw-light")

  # A number in a fixed-width font, the name after it light.
  def moss_supplier_number_and_name(number, name)
    return moss_supplier_unknown if number.blank?

    safe_join([tag.span(number, class: "font-monospace"), (tag.span(name, class: "fw-light") if name.present?)].compact, " ")
  end

  # A value of a synced creditor: a default ledger account, cost center or
  # sphere as its number and the name the master data give it.
  def refund_creditor_value(field, value)
    model = {ledger_account: WsjrdpLedgerAccount, cost_center: WsjrdpCostCenter, sphere: WsjrdpSphere}[field]
    return value.presence || moss_supplier_unknown unless model

    moss_supplier_number_and_name(value, value.presence && model.find_by(number: value)&.name)
  end

  # The warning above a refund personal account whose values differ from
  # what they should be, or a hint that it has no usable Moss supplier; nil
  # where all match.
  def refund_creditor_deviation_warning(account, deviations)
    return personal_account_without_supplier_hint(account, "mb-2") unless account.usable_supplier?
    return if deviations.empty?

    fields = deviations.keys.map { |field| t("people.refund_creditor.#{field}") }
    tag.div(class: "alert alert-warning py-2") do
      safe_join([icon(:"exclamation-triangle"), " Kreditor #{account.number} weicht ab bei: #{fields.join(", ")}"])
    end
  end

  def personal_account_without_supplier_hint(account, css)
    tag.div("Kreditor #{account.number} hat in Moss keinen Lieferanten oder einen gelöschten und wird nicht verglichen.",
      class: "#{css} text-muted")
  end

  def refund_creditor_deviation_summary
    tag.span(safe_join([icon(:"exclamation-triangle"), " weicht ab"]), class: "text-warning")
  end

  # The mark of a creditor value that differs from what it should be.
  def refund_creditor_deviation(deviations, field)
    return unless deviations.key?(field)

    content_tag(:span, class: "text-warning small ms-2") do
      safe_join([icon(:"exclamation-triangle"), " weicht ab, soll: #{deviations[field]}"])
    end
  end

  def moss_supplier_holder_hint(holder)
    "In Moss noch den Kontoinhaber eintragen: „#{holder.presence || "?"}“. Über die API lässt er sich nicht " \
      "setzen; Moss zeigt sonst den Kreditornamen und warnt beim Abgleich mit der Bank."
  end

  def moss_supplier_create_confirm(draft)
    "Kreditor „#{draft.creditor.name}“ jetzt in Moss anlegen? " \
      "Das legt einen echten Kreditor an und lässt sich hier nicht rückgängig machen."
  end

  # Why the form cannot be sent whatever it says; nil when it can.
  def moss_supplier_unavailable_reason(draft)
    Wsjrdp2027::MossSupplierCreation.new(draft, actor: nil).unavailable_reason
  end

  # The messages of a form field, under it.
  def moss_supplier_field_errors(form, attr)
    messages = form.errors[attr]
    tag.div(messages.to_sentence, class: "invalid-feedback d-block") if messages.any?
  end

  # A select's classes, marked invalid where its field has errors.
  def moss_supplier_select_class(form, attr)
    "form-select form-select-sm tom-select w-100 mw-100 mw-md-60ch#{" is-invalid" if form.errors[attr].any?}"
  end

  # [label, number] of every ledger account Moss offers.
  def moss_supplier_ledger_account_choices
    Wsjrdp2027::MossSupplierDraft.ledger_accounts.map { |account| [account.to_s, account.number] }
  end

  # [label, number] of every cost center Moss offers, the two refund ones
  # first.
  def moss_supplier_cost_center_choices(draft)
    preferred = draft.preferred_cost_centers
    centers = Wsjrdp2027::MossSupplierDraft.cost_centers
      .sort_by { |center| [preferred.index(center.number) || preferred.size, center.number] }
    centers.map { |center| [center.to_s, center.number] }
  end

  # [name, Moss id] of every team Moss offers.
  def moss_supplier_team_choices
    Wsjrdp2027::MossSupplierDraft.teams.map { |team| [team.to_s, team.moss_team_uuid] }
  end
end
