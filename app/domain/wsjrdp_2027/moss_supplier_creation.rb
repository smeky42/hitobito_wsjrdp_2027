# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027
  # Creates the person's creditor in Moss for real, as a draft has it: sends
  # POST v1/suppliers with a write token, then hands the new supplier to
  # Wsjrdp2027::MossSupplierCompletion, which stores and links it once Moss
  # has given it its number. Every attempt is kept as a
  # Wsjrdp2027::MossWriteRecord.
  #
  #   result = Wsjrdp2027::MossSupplierCreation.new(draft, actor: login_person).call
  #   result.outcome   # "created", "created_without_number", "unclear", "refused" or "blocked";
  #                    # "failed" when Hitobito failed before the POST,
  #                    # "created_not_stored" when it failed after a POST that worked
  class MossSupplierCreation
    ACTION = "create_supplier"
    FAILURE_STAGES = {"failed" => "vor dem Aufruf", "unclear" => "während des Aufrufs",
                      "created_not_stored" => "nach dem Anlegen in Moss"}.freeze

    # problems: Moss's errors of a refusal (Wsjrdp::Moss::Error::Problem).
    Result = Data.define(:outcome, :supplier_id, :account, :message, :record, :problems)

    def initialize(draft, actor:)
      @draft = draft
      @person = draft.creditor.person
      @actor = actor
    end

    def call
      reason = MossWriteRecord.with_person_lock(@person, ACTION) do
        found = blocked_reason
        start unless found
        found
      end
      return Result.new(outcome: "blocked", supplier_id: nil, account: nil, message: reason, record: nil, problems: []) if reason

      created
    rescue Wsjrdp::Moss::UnclearOutcome => e
      finish("unclear", message: "Ob Moss den Kreditor angelegt hat, ist offen: #{e.message}. " \
        "Nicht wiederholen, sondern in Moss nach „#{@draft.creditor.name}“ suchen.", error: e)
    rescue Wsjrdp::Moss::Error => e
      finish("refused", message: "Moss hat abgelehnt: #{e.message}", error: e)
    rescue => e
      raise unless @record

      finish(failure_outcome, supplier_id: @supplier_id, error: e,
        message: "Abgebrochen #{FAILURE_STAGES.fetch(failure_outcome)}#{" (#{@supplier_id})" if @supplier_id}: " \
                 "#{e.class.name}: #{e.message}")
    end

    # Why no call may be made whatever the form says, nil when it may: the
    # form says so beside its button.
    def unavailable_reason
      return "Die Person hat schon einen Kreditor." if WsjrdpPersonalAccount.representing(@person).exists?
      return "Kein Moss-Konto mit Scope write." unless @draft.account_key

      earlier = MossWriteRecord.blocking(@person, ACTION)
      "Schon versucht am #{earlier.started_at} (#{earlier.outcome}); erst nachsehen: #{earlier.path}" if earlier
    end

    def blocked_reason = unavailable_reason || ("Das Formular ist noch nicht vollständig." if @draft.blocking?)

    private

    def start
      @record = MossWriteRecord.start(@person, action: ACTION, data: {
        "actor_id" => @actor.id, "origin" => @draft.origin, "account_key" => @draft.account_key,
        "trace_id" => @draft.trace_id, "account_holder" => @draft.account_holder, "body" => @draft.body
      })
    end

    def created
      progress("create")
      @posting = true
      answer = client.post(MossSupplierDraft::PATH, body: @draft.body, headers: @draft.headers)
      @supplier_id = answer.location.to_s.split("/").last.presence || answer.body.dig("data", "id")
      @record.finish(outcome: "created_without_number", exchanges: client.transcript.exchanges, data: {
        "supplier_id" => @supplier_id, "message" => "In Moss angelegt (#{@supplier_id}), wartet auf die Kreditornummer."
      })
      completion = MossSupplierCompletion.new(@record, actor: @actor, by: "request", client: client).call
      Result.new(outcome: (completion.outcome == "created") ? "created" : "created_without_number",
        supplier_id: @supplier_id, account: completion.account, message: completion.message, record: @record,
        problems: [])
    end

    def progress(step) = @record.progress(step: step, exchanges: client.transcript.exchanges)

    def client = @client ||= Wsjrdp::Sync::MossApi.client(Wsjrdp::Sync::MossApi.credential(@draft.account_key))

    def failure_outcome
      return "created_not_stored" if @supplier_id

      @posting ? "unclear" : "failed"
    end

    def finish(outcome, message:, supplier_id: nil, error: nil)
      @record&.finish(outcome: outcome, exchanges: @client ? @client.transcript.exchanges : [], data: {
        "supplier_id" => supplier_id, "message" => message, "error" => error && error_data(error)
      })
      Result.new(outcome: outcome, supplier_id: supplier_id, account: nil, message: message, record: @record,
        problems: Array(error.try(:problems)))
    end

    def error_data(error)
      {"class" => error.class.name, "message" => error.message,
       "status" => error.try(:status), "problems" => Array(error.try(:problems)).map(&:to_h)}
    end
  end
end
