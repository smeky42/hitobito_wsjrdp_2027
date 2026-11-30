# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Creating a person's creditor in Moss, from the Beitrag page or the Abmeldung
# page (`origin`): new opens the form, create sends it
# (Wsjrdp2027::MossSupplierCreation) unless something on the form stops it,
# and shows the form again with Moss's errors when Moss refuses.
class Person::MossSupplierController < ApplicationController
  before_action :authorize_action

  helper_method :person, :origin, :origin_path

  def new
    @draft = draft
    respond
  end

  def create
    @draft = draft(params.fetch(:moss_supplier, {}).permit(*Wsjrdp2027::MossSupplierDraft::FIELDS))
    @result = Wsjrdp2027::MossSupplierCreation.new(@draft, actor: login_person).call if @draft && !@draft.blocking?
    @record = @result&.record
    respond
  end

  # While Moss gives the number: the page asks again and again, after growing
  # pauses; after WAIT_LIMIT a background job takes over.
  def refresh
    @record = Wsjrdp2027::MossWriteRecord.open_for(person, Wsjrdp2027::MossSupplierCreation::ACTION)
    @completion = complete_record("page") if @record
    respond
  end

  # Kreditor aus Moss übernehmen: one more read, from a button.
  def complete
    @record = Wsjrdp2027::MossWriteRecord.open_for(person, Wsjrdp2027::MossSupplierCreation::ACTION)
    @completion = complete_record("button") if @record
    respond(:refresh)
  end

  # Abbrechen: what stood there before the form.
  def cancel
    respond
  end

  private

  def respond(template = action_name)
    respond_to do |format|
      format.turbo_stream { render template }
      format.html { redirect_to origin_path }
    end
  end

  def person = @person ||= Person.find(params[:person_id])

  def origin = Wsjrdp2027::MossSupplierDraft::ORIGINS.include?(params[:origin]) ? params[:origin] : "fee"

  def origin_path = (origin == "deregistration") ? person_deregistration_path(person) : person_fee_path(person)

  # None where the person has a creditor already.
  def draft(values = {})
    return if WsjrdpPersonalAccount.representing(person).exists?

    Wsjrdp2027::MossSupplierDraft.new(person, actor: login_person, origin: origin, values: values.to_h)
  end

  def complete_record(by)
    completion = Wsjrdp2027::MossSupplierCompletion.new(@record, actor: login_person, by: by).call
    start_background_job if completion.outcome == "waiting" && helpers.moss_supplier_poll_in(@record).nil?
    completion
  end

  # Started once; again after it gave up, when the button asks.
  def start_background_job
    background = @record.content["background"]
    MossSupplierCompletionJob.start(@record) if background.nil? || background["given_up_at"]
  end

  def authorize_action
    authorize!(:update_finance, person)
    authorize!(:create, WsjrdpPersonalAccount)
  end
end
