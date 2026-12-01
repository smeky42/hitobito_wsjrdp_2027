# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027::PaperTrail::VersionDecorator
  # A log entry of the wagon (Wsjrdp::LogEvents) is shown by its own rules,
  # also when its item is not its main (where the core would show an
  # association change), and never fails the log page.
  def changes
    return super unless Wsjrdp::LogEvents.wsjrdp?(event)

    content_tag(:div, wsjrdp_event_text)
  end

  # The changes in short, "Betrag 400,00€ → 450,00€, IBAN … → …".
  def compact_changeset
    safe_join(model.changeset.map do |attr, (from, to)|
      safe_join([item_class.human_attribute_name(attr), " ",
        normalize(attr, from).presence || WSJRDP_MISSING_VALUE, " → ",
        normalize(attr, to).presence || WSJRDP_MISSING_VALUE])
    end, ", ")
  end

  # Who made the change, as plain text.
  def author_name = h.strip_tags(author.to_s).presence

  # The author as the core's event texts name them ("Account wurde von
  # %{user} übernommen."): the person's name where an id is stored.
  def whodunnit
    model.perpetrator&.to_s || super
  end

  # A debit's change in a person's log names the debit by its id; a family
  # link's names the other person as the person page does.
  def association_change
    return family_member_change if item_class <= ::FamilyMember
    return deregistration_change if item_class <= ::WsjrdpDeregistration
    return super unless item_class <= ::WsjrdpDirectDebitPreNotification

    text = I18n.t("version.association_change.wsjrdp_direct_debit_pre_notification.#{model.event}",
      model: safe_join([item_class.model_name.human, " ",
        pre_notification_link(model.item_id, model.item)]),
      changeset: (model.event == "update") ? changeset_list : nil)
    h.sanitize(text, tags: %w[i a], attributes: %w[href target rel])
  end

  private

  # The other person as on the person page (Wsjrdp2027::PeopleHelper
  # #wsjrdp_person_list_entry, without the bold): the contingent role, muted
  # and smaller, the name linked where the viewer may see that person, the
  # relation behind it. A link whose person is gone keeps the core's label.
  def family_member_change
    link = reifyed_item
    other = link.respond_to?(:other) ? link.other : nil
    label = other ? family_member_label(link, other) : label_with_fallback(link)
    text = I18n.t("version.association_change.family_member.#{model.event}",
      label: label, changeset: (model.event == "update") ? changeset_list : nil)
    h.sanitize(text, tags: %w[i a span], attributes: %w[href class])
  end

  def family_member_label(link, other)
    safe_join([
      content_tag(:span, other.wsjrdp_role, class: "small text-muted me-1"),
      h.link_to_if(can?(:show, other), other.short_full_name_with_nickname, h.person_path(other)),
      " (#{link.relation_label})"
    ])
  end

  # A change of a deregistration row (WsjrdpDeregistration), named by its
  # number, one line per changed value in the words of the Abmeldung page:
  # the columns by the person's accessor names, the keys of form_snapshot and
  # of the receipt as Wsjrdp2027::DeregistrationWording says them.
  def deregistration_change
    number = (reifyed_item.try(:number) || model.item&.try(:number)).to_s
    lines = deregistration_change_lines
    text = I18n.t("version.association_change.wsjrdp_deregistration.#{model.event}", number: number)
    h.safe_join([text, *lines], h.tag.br)
  end

  # The lines of Wsjrdp2027::DeregistrationWording.row_change_lines, plain
  # text escaped for the log.
  def deregistration_change_lines
    Wsjrdp2027::DeregistrationWording.row_change_lines(model.changeset, eur: ->(value) { h.format_eur_de(value) })
      .map { |line| ERB::Util.html_escape(line) }
  end

  # "#<id>", linked where the viewer may open it.
  def pre_notification_link(id, debit)
    h.link_to_if(debit && can?(:log, debit), "##{id}",
      h.wsjrdp_direct_debit_pre_notification_path(id), target: "_blank", rel: "noopener")
  end

  # What a value of a log entry shows when it is missing or empty.
  WSJRDP_MISSING_VALUE = "–"

  # The sentence of the event with its params, then a line per detail; for an
  # event the register does not know, or whose sentence cannot be made, the
  # generic line and every key with its value.
  def wsjrdp_event_text
    data = Wsjrdp::LogEvents.data(model)
    definition = Wsjrdp::LogEvents.definition(event)
    return wsjrdp_generic_text(data) unless definition

    begin
      wsjrdp_sentence(definition, data)
    rescue I18n::ArgumentError
      wsjrdp_generic_text(data)
    end
  end

  def wsjrdp_sentence(definition, data)
    params = definition.fetch(:params, {}).to_h { |key, type| [key, wsjrdp_value(type, data[key.to_s])] }
    lines = [I18n.t("version.#{event}", **params, raise: true).html_safe]
    definition.fetch(:details, {}).each do |key, type|
      next unless data.key?(key.to_s)

      label = I18n.t("version.wsjrdp_data.#{key}", default: key.to_s)
      lines << I18n.t("version.wsjrdp_detail",
        label: ERB::Util.html_escape(label), value: wsjrdp_value(type, data[key.to_s])).html_safe
    end
    h.safe_join(lines, h.tag.br)
  end

  def wsjrdp_generic_text(data)
    lines = [I18n.t("version.wsjrdp_generic", event: ERB::Util.html_escape(event)).html_safe]
    lines += data.map do |key, value|
      ERB::Util.html_escape("#{key}: #{(value.is_a?(Hash) || value.is_a?(Array)) ? value.to_json : value}")
    end
    h.safe_join(lines, h.tag.br)
  end

  # A value of a log entry by its type, escaped: :text (on one line), :date
  # (an ISO date), :cents (EUR), :person and :group (by id, "#<id>" for none),
  # :list (of texts), :note_category (its label, else as stored),
  # :pre_notification (by id). A value its type cannot read is shown as stored.
  def wsjrdp_value(type, value)
    return WSJRDP_MISSING_VALUE if value.nil? || value == "" || value == []

    ERB::Util.html_escape(wsjrdp_value_text(type, value))
  rescue ArgumentError, TypeError
    ERB::Util.html_escape(value.to_s.squish)
  end

  def wsjrdp_value_text(type, value)
    case type
    when :date then I18n.l(Date.iso8601(value.to_s))
    when :cents then h.format_cents_de(Integer(value))
    when :person then wsjrdp_record_label(::Person, value)
    when :group then wsjrdp_record_label(::Group.with_deleted, value)
    when :list then Array(value).map { |element| element.to_s.squish }.join(", ")
    when :note_category then wsjrdp_note_category_label(value.to_s)
    when :pre_notification
      pre_notification_link(Integer(value), ::WsjrdpDirectDebitPreNotification.find_by(id: Integer(value)))
    else value.to_s.squish
    end
  end

  def wsjrdp_record_label(scope, id) = scope.find_by(id: Integer(id))&.to_s || "##{id}"

  def wsjrdp_note_category_label(category)
    return category unless category.match?(/\A\w+\z/)

    I18n.t("version.wsjrdp_note_categories.#{category}", default: category)
  end

  ALLERGY_ATTRS = Wsjrdp2027::Person::JamboreeData::ALLERGIES.map { |allergy| "allergy_#{allergy}" }.freeze
  COMFORT_ATTRS = Wsjrdp2027::Person::JamboreeData::COMFORT_ATTRS.map(&:to_s).freeze

  # Every answer of the page "Daten für den Veranstalter": the keys of
  # people.jamboree_data and the person columns the page edits as well.
  JAMBOREE_PAGE_ATTRS = (Wsjrdp2027::Person::JamboreeData::ATTRS.map(&:to_s) +
    %w[shirt_size uniform_size uniform_long_sleeve uniform_order headgear diet]).freeze

  # An allergy's box is named by its allergen alone ("Milch"), which says
  # nothing in the log; there it is "Allergie Milch".
  def attribute_change_args(attr, from, to)
    args = super
    return args unless ALLERGY_ATTRS.include?(attr.to_s)

    args.merge(attr: I18n.t("people.jamboree_data.allergy_log_attr", allergy: args[:attr]))
  end

  # Three jsonb store keys hold something the core would render with #to_s:
  # additional_info["finance_group_ids"] on a person is a Hash of group id =>
  # tokens (doc/roles.md -> "Finance on a group's page"),
  # additional_info["deregistration_record"] on a person the kind of a
  # deregistration and what its documents carry
  # (an older entry, from before the deregistration had its table), and
  # additional_info["cost_center_numbers"] on a group an Array of cost-center
  # numbers. Each is rendered per element instead. The person's active
  # installment plan (wsjrdp_raw_installments_eur, an Array of decimals) is
  # written out as text, its payment method
  # by its label, and an i18n_enum attribute by its labels. An answer of
  # "Daten für den Veranstalter" as stored, with its label (jamboree_change).
  def attribute_change(attr, from, to)
    return jamboree_change(attr, from, to) if jamboree_page_attr?(attr)

    case attr.to_s
    when "wsjrdp_raw_installments_eur" then raw_installments_eur_change(attr, from, to)
    when "wsjrdp_installments_payment_method" then payment_method_change(attr, from, to)
    when "finance_group_ids" then finance_group_ids_change(from, to)
    when LEGACY_DEREGISTRATION_RECORD_KEY then deregistration_record_change(from, to)
    when "cost_center_numbers" then cost_center_numbers_change(from, to)
    else
      i18n_enum_attr?(attr) ? i18n_enum_change(attr, from, to) : super
    end
  end

  # An attribute with labels from i18n_enum (the language levels of the
  # Zusatzdaten, gender) is written out by its labels, "Grundkenntnisse"
  # rather than "basic"; a value without a label as stored.
  def i18n_enum_attr?(attr) = item_class.respond_to?(:"#{attr}_labels")

  # Overrides the core's value formatting of every attribute change
  # (PaperTrail::VersionDecorator#attribute_change_args, and
  # #compact_changeset): an amount in cents (amount_cents, …) as euros,
  # "450,00€".
  def normalize(attr, value)
    return super unless attr.to_s.end_with?("_cents") && value.is_a?(Integer)

    h.h(h.format_cents_de(value, zero_cents: ",00", space: ""))
  end

  def jamboree_page_attr?(attr) = item_class <= ::Person && JAMBOREE_PAGE_ATTRS.include?(attr.to_s)

  # The value as stored and, where it differs, its label in brackets:
  # "severe [Schwere anaphylaktische Reaktion (lebensbedrohlich)]",
  # "true [Langarm]", "false [unwohl]", "2027-07-30 [30.07.2027]"; a free text
  # as it is, and a value labelled just Ja or Nein ("true", "no") too.
  def jamboree_change(attr, from, to)
    from = jamboree_value_text(attr, from)
    to = jamboree_value_text(attr, to)
    key = attribute_change_key(from, to)
    return "" unless key

    I18n.t("version.attribute_change.#{key}",
      **attribute_change_args(attr, nil, nil),
      from: ERB::Util.html_escape(from), to: ERB::Util.html_escape(to)).html_safe
  end

  def jamboree_value_text(attr, value)
    return nil if value.nil? || value == "" || value == []

    stored = value.is_a?(Array) ? value.join(", ") : value.to_s
    label = jamboree_value_label(attr.to_s, value)
    (label.blank? || label == stored || %w[ja nein].include?(label.downcase)) ? stored : "#{stored} [#{label}]"
  end

  def jamboree_value_label(attr, value) # rubocop:disable Metrics/CyclomaticComplexity
    case attr
    when "medical_equipment_needs"
      Array(value).map { |v| I18n.t("activerecord.attributes.person.jamboree_medical_equipment.#{v}", default: v) }.join(", ")
    when "uniform_long_sleeve" then I18n.t("people.additional_info_fields.#{value ? "long_sleeve" : "short_sleeve"}")
    when "uniform_order" then I18n.t("people.additional_info_fields.#{value ? "answer_yes" : "answer_no"}")
    when *COMFORT_ATTRS then I18n.t("people.jamboree_data.#{value ? "comfortable" : "uncomfortable"}")
    when "headgear" then Settings.headgear[value.to_s]
    when "diet" then Settings.diets[value.to_s]
    else
      if i18n_enum_attr?(attr) then item_class.public_send(:"#{attr}_labels")[value.to_s.to_sym]
      elsif value == true || value == false then I18n.t("global.#{value ? "yes" : "no"}")
      elsif value.respond_to?(:strftime) then I18n.l(value.to_date)
      end
    end
  end

  def i18n_enum_change(attr, from, to)
    labels = item_class.public_send(:"#{attr}_labels")
    from = labels.fetch(from.to_s.to_sym, from) if from.present?
    to = labels.fetch(to.to_s.to_sym, to) if to.present?
    key = attribute_change_key(from, to)
    return "" unless key

    I18n.t("version.attribute_change.#{key}",
      attr: item_class.human_attribute_name(attr),
      from: ERB::Util.html_escape(from), to: ERB::Util.html_escape(to)).html_safe
  end

  # The plan written out, e.g. "2026-02: 312,50€, 2026-03: 500€".
  def raw_installments_eur_change(attr, from, to)
    from = raw_installments_eur_text(from)
    to = raw_installments_eur_text(to)
    key = attribute_change_key(from, to)
    return "" unless key

    I18n.t("version.attribute_change.#{key}",
      attr: item_class.human_attribute_name(attr),
      from: ERB::Util.html_escape(from), to: ERB::Util.html_escape(to)).html_safe
  end

  # "Lastschrift" / "Überweisung".
  def payment_method_change(attr, from, to)
    from = Wsjrdp2027::ParticipationFee.payment_method_label(from)
    to = Wsjrdp2027::ParticipationFee.payment_method_label(to)
    key = attribute_change_key(from, to)
    return "" unless key

    I18n.t("version.attribute_change.#{key}",
      attr: item_class.human_attribute_name(attr),
      from: ERB::Util.html_escape(from), to: ERB::Util.html_escape(to)).html_safe
  end

  # The stored plan [starting year, euros per month from January] written
  # out; nil for none, "keine Raten" for a plan of zeros only.
  def raw_installments_eur_text(value)
    plan = Wsjrdp2027::InstallmentPlan.from_raw_eur(Array(value))
    return nil if plan.nil?

    h.installments_text(plan.yme_list) || "keine Raten"
  end

  # Until migration 20261115000100 a person's deregistration lived in one key
  # of additional_info; the log's older entries still carry its changes. Its
  # sub-keys are the values Wsjrdp2027::DeregistrationWording words (KEYS) --
  # and form_mailings, which was logged on its own and has no line here.
  LEGACY_DEREGISTRATION_RECORD_KEY = "deregistration_record"

  # One line per changed value of an older entry's sub-object, in the order
  # the edit form asked for them and in the words the Abmeldung page's flash
  # uses. A value it does not word has no line.
  def deregistration_record_change(from, to)
    wording = Wsjrdp2027::DeregistrationWording
    before = deregistration_record_hash(from)
    after = deregistration_record_hash(to)
    lines = wording::KEYS
      .reject { |key| wording.same?(key, before[key], after[key]) }
      .map { |key| wording.describe_change(key, before[key], after[key]) }

    h.safe_join(lines, h.tag.br)
  end

  # The stored sub-object with string keys; anything but a Hash counts as no
  # values, so a nil side (the key added or removed) works like an empty one.
  def deregistration_record_hash(value)
    value.is_a?(Hash) ? value.stringify_keys : {}
  end

  # One line per number added and one per number removed, the removals first
  # and each group by number. A change that leaves the SET alone (a reordering)
  # has no line at all.
  def cost_center_numbers_change(from, to)
    old_numbers = cost_center_numbers(from)
    new_numbers = cost_center_numbers(to)

    lines = (old_numbers - new_numbers).sort.map { |number| cost_center_numbers_line("removed", number) } +
      (new_numbers - old_numbers).sort.map { |number| cost_center_numbers_line("added", number) }

    h.safe_join(lines, h.tag.br)
  end

  # The stored value as an Array of numbers; nil (the key added or removed)
  # works like an empty list.
  def cost_center_numbers(value) = Array(value).map(&:to_s)

  def cost_center_numbers_line(key, number)
    I18n.t("version.cost_center_numbers.#{key}",
      cost_center: ERB::Util.html_escape(cost_center_label(number))).html_safe
  end

  # The cost center the number names; a number without a master record is shown
  # as it is.
  def cost_center_label(number)
    WsjrdpCostCenter.find_by(number: number)&.to_s || number
  end

  def finance_group_ids_change(from, to)
    old_tokens = finance_group_ids_tokens(from)
    new_tokens = finance_group_ids_tokens(to)

    lines = (old_tokens.keys | new_tokens.keys)
      .reject { |id| old_tokens.fetch(id, []) == new_tokens.fetch(id, []) }
      .map { |id| [finance_group_name(id), id, old_tokens.fetch(id, []), new_tokens.fetch(id, [])] }
      .sort_by { |name, id, _old, _new| [name, id] }
      .map { |name, _id, old, new| finance_group_ids_line(name, old, new) }
      .compact_blank

    h.safe_join(lines, h.tag.br)
  end

  # The stored value as {group id => tokens}; anything but a Hash counts as no
  # entries, so a nil side (the key added or removed) works like an empty one.
  def finance_group_ids_tokens(value)
    return {} unless value.is_a?(Hash)

    value.to_h { |id, tokens| [id.to_s, Person.finance_group_tokens(tokens)] }
  end

  def finance_group_ids_line(name, old_tokens, new_tokens)
    from = finance_group_ids_token_list(old_tokens)
    to = finance_group_ids_token_list(new_tokens)
    key = attribute_change_key(from, to)
    return "" unless key

    attr = I18n.t("version.finance_group_ids.attr", group: ERB::Util.html_escape(name))
    I18n.t("version.attribute_change.#{key}", attr: attr, from: from, to: to).html_safe
  end

  def finance_group_ids_token_list(tokens)
    tokens
      .map { |token| ERB::Util.html_escape(I18n.t("version.finance_group_ids.tokens.#{token}", default: token)) }
      .join(", ")
  end

  # Group is paranoid, so a deleted group still has a name; an id that resolves
  # to nothing is shown as "#<id>".
  def finance_group_name(id)
    Group.with_deleted.find_by(id: id)&.to_s || "##{id}"
  end
end
