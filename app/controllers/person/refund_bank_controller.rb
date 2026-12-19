# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Changes the bank details the refund of the person's current deregistration
# goes to, from values chosen on the reconciliation page of personal accounts
# and people. The form shows in a panel of that page.
class Person::RefundBankController < ApplicationController
  before_action :authorize_action
  before_action :remember_previous_values

  helper_method :person, :account, :picks, :form_target, :previous_values, :new_values, :comment, :sources,
    :note_prefix

  def edit
    add_lock_error
    respond_to { |format| format.turbo_stream { render_form } }
  end

  def update
    if save_refund_bank
      flash[:notice] = t("people.refund_bank.saved", name: person.full_name)
      render turbo_stream: turbo_stream.action(:refresh, nil)
    else
      render_form(status: :unprocessable_entity)
    end
  end

  private

  def person = @person ||= Person.find(params[:person_id])

  # The person's bank account is one of the sources the form can show.
  def authorize_action
    authorize!(:update_deregistration, person)
    authorize!(:show_finance, person)
  end

  def account
    authorize!(:show, WsjrdpPersonalAccount)
    @account ||= WsjrdpPersonalAccount.find_by!(number: params[:personal_account]).tap do |found|
      raise ActiveRecord::RecordNotFound unless found.stands_for?(person)
    end
  end

  def picks = Wsjrdp2027::BankDetailSources.picks(params)

  def sources = @sources ||= Wsjrdp2027::BankDetailSources.new(account, person)

  def remember_previous_values
    @previous_values = sources.values("deregistration")
  end

  attr_reader :previous_values

  def new_values = @new_values ||= sources.values_after("deregistration", picks)

  def comment = params[:comment].to_s.strip

  def note_prefix = t("people.refund_bank.note_prefix")

  def form_target = Wsjrdp2027::BankDetailSources.panel_target(params[:target], "bank_takeover")

  def add_lock_error
    lock = sources.refund_lock
    person.errors.add(:base, t("people.refund_bank.lock.#{lock}")) if lock
    lock
  end

  def render_form(status: :ok)
    render turbo_stream: turbo_stream.update(form_target, partial: "person/refund_bank/form"), status: status
  end

  def save_refund_bank
    return false if add_lock_error

    changed = Wsjrdp2027::BankDetailSources::FIELDS.any? do |field|
      sources.changed?(field, previous_values[field], new_values[field])
    end
    unless changed
      person.errors.add(:base, t("people.refund_bank.unchanged"))
      return false
    end

    iban = new_values["iban"]
    if iban.present? && !IBANTools::IBAN.valid?(iban)
      person.errors.add(:base, t("people.refund_bank.invalid_iban"))
      return false
    end

    person.attributes = sources.attributes_for("deregistration", picks)
    Person.transaction do
      raise ActiveRecord::Rollback unless person.save

      Note.create!(subject: person, author: current_user, text: "#{note_prefix}: #{comment}") if comment.present?
      true
    end
  end
end
