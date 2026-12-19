# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Changes the bank account of a person. Optionally also in the
# person's pre notified direct debits -- those the viewer may :update
# (Fin::DebitEditing), with the account and the mandate (reference and date).
class Person::BankAccountController < ApplicationController
  ATTRS = %i[sepa_name sepa_address sepa_mail sepa_iban sepa_bic sepa_mandate_id sepa_mandate_date].freeze
  DEBIT_ATTRS = {dbtr_name: :sepa_name, dbtr_address: :sepa_address, dbtr_iban: :sepa_iban,
                 dbtr_bic: :sepa_bic}.freeze

  before_action :authorize_action

  helper_method :person, :editable_debits, :locked_debits, :skipped_debits, :comment, :selected_debit_ids, :previous_mandate_date,
    :stored_account, :mandate_id_kept_for_new_iban?, :takeover_account, :form_target, :in_panel?, :picks

  # With personal_account and pick[field] = source, the form starts with the
  # values chosen on the reconciliation page of personal accounts and people.
  def edit
    remember_stored_values
    person.attributes = bank_detail_sources.attributes_for("person", picks) if takeover_account
  end

  # Abbrechen in the form: the section's button, back in its place.
  def buttons
    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to person_fee_path(person) }
    end
  end

  # The SEPA mandate with the person's current account as a PDF, signed on
  # the mandate date (or `signed_on`); in the browser, or as a download with
  # `download`.
  def mandate
    return head :unprocessable_entity if Wsjrdp2027::SepaMandateRequirements.missing(person).any?

    pdf = Wsjrdp2027::Export::Pdf::Registration.render_sepa_mandate(person, signed_on: signed_on)
    send_data pdf, type: :pdf, filename: "SEPA-Mandat-#{person.id}.pdf",
      disposition: params[:download].present? ? "attachment" : "inline"
  end

  def update
    authorize_selected_debits
    remember_stored_values
    person.attributes = account_params
    # The mandate date: only over a stored one, and kept while a direct debit
    # is announced (SepaMandateDateHelper).
    mandate_date_valid = helpers.sepa_mandate_date_valid?(person, params.dig(:person, :sepa_mandate_date)) &&
      helpers.sepa_mandate_date_kept?(person)
    if [mandate_id_valid?, mandate_date_valid].all? && save_account
      leave_form
    else
      respond_to do |format|
        format.turbo_stream { render :edit, status: :unprocessable_entity }
        format.html { render :edit, status: :unprocessable_entity }
      end
    end
  end

  private

  def person = @person ||= Person.find(params[:person_id])

  # Where the form shows: the person's bank account section, or the panel
  # on the reconciliation page that the request names.
  def form_target
    Wsjrdp2027::BankDetailSources.panel_target(params[:target], helpers.bank_account_actions_id(person))
  end

  def in_panel? = form_target != helpers.bank_account_actions_id(person)

  def picks = Wsjrdp2027::BankDetailSources.picks(params)

  def bank_detail_sources = Wsjrdp2027::BankDetailSources.new(takeover_account, person)

  def takeover_account
    return @takeover_account if defined?(@takeover_account)

    if params[:personal_account].present? && can?(:show, WsjrdpPersonalAccount)
      account = WsjrdpPersonalAccount.find_by(number: params[:personal_account])
    end
    @takeover_account = (account if account&.stands_for?(person))
  end

  def authorize_action
    authorize!(:update_finance, person)
  end

  # The announced debits; one to be skipped (try_skip) is left as it is (the
  # form names it, the account does not reach it).
  def announced_debits
    @announced_debits ||= pre_notified_debits.reject(&:try_skip)
  end

  def skipped_debits = @skipped_debits ||= pre_notified_debits.select(&:try_skip)

  def pre_notified_debits
    @pre_notified_debits ||= person.direct_debit_pre_notifications.where(payment_status: "pre_notified").to_a
  end

  # The announced debits the viewer may change, and those they may not (the
  # form names them, the account does not reach them).
  def editable_debits = @editable_debits ||= announced_debits.select { |debit| can?(:update, debit) }

  def locked_debits = announced_debits - editable_debits

  # IBAN and BIC without spaces and upper case, as the SEPA files write them;
  # the IBAN is validated by the person (Person#validate_iban_format).
  def account_params
    attrs = params.require(:person).permit(ATTRS)
    %i[sepa_iban sepa_bic].each do |attr|
      attrs[attr] = attrs[attr].to_s.gsub(/\s+/, "").upcase if attrs.key?(attr)
    end
    attrs[:sepa_mandate_id] = attrs[:sepa_mandate_id].to_s.strip.downcase if attrs.key?(:sepa_mandate_id)
    attrs
  end

  def comment = params[:comment].to_s.strip

  # The mandate date before this change; nil until the print of the
  # registration sets it.
  def previous_mandate_date
    return @previous_mandate_date if defined?(@previous_mandate_date)

    @previous_mandate_date = person.sepa_mandate_date
  end

  def remember_stored_values
    stored_account
    previous_mandate_date
  end

  # IBAN and mandate reference as stored before this change.
  def stored_account
    @stored_account ||= {iban: person.sepa_iban.to_s.gsub(/\s+/, "").upcase, mandate_id: person.sepa_mandate_id}
  end

  # A new IBAN under the stored mandate reference (the form's hint).
  def mandate_id_kept_for_new_iban?
    iban = person.sepa_iban.to_s.gsub(/\s+/, "").upcase
    iban.present? && iban != stored_account[:iban] && person.sepa_mandate_id == stored_account[:mandate_id]
  end

  def signed_on
    # The mandate date is required (SepaMandateRequirements).
    Wsjrdp::DateInput.parse_or_nil(params[:signed_on]) || person.sepa_mandate_date
  end

  # Without a form submitted (edit) all editable debits are preselected.
  def selected_debit_ids
    return editable_debits.map(&:id) unless params.key?(:person)

    Array(params[:debit_ids]).map(&:to_i) & editable_debits.map(&:id)
  end

  # A debit sent along that the viewer may not change is refused.
  def authorize_selected_debits
    requested = Array(params[:debit_ids]).map(&:to_i)
    locked_debits.each { |debit| authorize!(:update, debit) if requested.include?(debit.id) }
  end

  def mandate_id_valid?
    return true if Wsjrdp2027::SepaMandateId.valid_for?(person.sepa_mandate_id, person.id)

    person.errors.add(:sepa_mandate_id, t("people.sepa_account.mandate_id_invalid", id: person.id))
    false
  end

  def save_account
    Person.transaction do
      raise ActiveRecord::Rollback unless person.save

      @updated_debits = editable_debits.select { |debit| selected_debit_ids.include?(debit.id) }
      @updated_debits.each { |debit| debit.update!(debit_changes) }
      Note.create!(subject: person, author: current_user, text: note_text) if comment.present?
      true
    end
  end

  # The account and the mandate in the debit: a new account comes with its
  # own mandate, reference and date together.
  def debit_changes
    changes = DEBIT_ATTRS.transform_values { |attr| person.public_send(attr) }
    changes[:dbtr_iban] = Wsjrdp2027::SepaAccount.iban(person)
    changes[:dbtr_bic] = Wsjrdp2027::SepaAccount.bic(person).presence
    changes[:mandate_date] = person.sepa_mandate_date
    changes[:mandate_id] = person.sepa_mandate_id
    changes
  end

  def note_text = "#{t("people.sepa_account.note_prefix")}: #{comment}"

  def leave_form
    notice = if @updated_debits.any?
      t("people.sepa_account.saved_with_debits",
        dates: @updated_debits.map { |debit| I18n.l(debit.collection_date) }.join(", "))
    else
      t("people.sepa_account.saved")
    end
    if in_panel?
      flash[:notice] = "#{person.full_name}: #{notice}"
    else
      flash[:bank_account_notice] = {"person_id" => person.id, "text" => notice}
    end
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.action(:refresh, nil) }
      format.html { redirect_to person_fee_path(person) }
    end
  end
end
