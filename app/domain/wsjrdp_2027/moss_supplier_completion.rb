# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027
  # Brings a supplier created in Moss into Hitobito once Moss has given it its
  # creditor number: reads it back, stores it as a WsjrdpPersonalAccount the
  # way the supplier sync would, and links it to the person -- and, from the
  # Abmeldung page, as the refund account of the current deregistration.
  # Moss gives the number a moment after the supplier is created, so this runs
  # again and again: from the page while it waits, from a background job, from
  # a button, and from the supplier sync (read: false, the sync has read it).
  #
  #   result = Wsjrdp2027::MossSupplierCompletion.new(record, actor: login_person, by: "button").call
  #   result.outcome   # "created" or "waiting"
  class MossSupplierCompletion
    Result = Data.define(:outcome, :account, :message)

    def initialize(record, actor:, by:, read: true, client: nil)
      @record = record
      @actor = actor
      @by = by
      @read = read
      @client = client
      @exchanges_before = client&.transcript&.exchanges&.size
    end

    def call
      @record.with_lock do
        @content = @record.content
        @record.open? ? complete : Result.new(outcome: @content["outcome"], account: account_of(@content),
          message: @content["message"])
      end
    end

    private

    def complete
      account = existing_account || stored_account
      account ? created(account) : waiting
    rescue Wsjrdp::Moss::Error, Wsjrdp::Credentials::Error => e
      waiting("Nachlesen in Moss gescheitert: #{e.message}")
    end

    def person = @person ||= ::Person.find(@content["person_id"])

    def supplier_id = @content["supplier_id"]

    def account_of(content) = content["account_number"] && WsjrdpPersonalAccount.find_by(number: content["account_number"])

    def existing_account = WsjrdpPersonalAccount.find_by(moss_uuid: supplier_id)

    def stored_account
      return unless @read

      @supplier = client.get("#{MossSupplierDraft::PATH}/#{supplier_id}", headers: trace_headers)["data"] || {}
      attributes = Wsjrdp::Sync::MossApi::Suppliers.new(sync_context).account_attributes(@supplier)
      return unless attributes[:number]

      WsjrdpPersonalAccount.find_by(number: attributes[:number]) || WsjrdpPersonalAccount.create!(attributes)
    end

    def created(account)
      other = account.represented_person_id && account.represented_person_id != person.id
      unless other
        ActiveRecord::Base.transaction do
          account.link_represented_person!(person.id, link_meta) if account.represented_person_id.nil?
          link_refund_account(account)
        end
      end
      message = other ? "Kreditor #{account} in Moss angelegt, steht aber schon für Person #{account.represented_person_id}; " \
        "nicht verknüpft." : "Kreditor #{account} in Moss angelegt und mit der Person verknüpft."
      @record.append(outcome: "created", exchanges: exchanges, data: attempt_data.merge(
        "account_number" => account.number, "completed_by" => @by, "supplier" => @supplier || @content["supplier"],
        "message" => message
      ))
      Result.new(outcome: "created", account: account, message: message)
    end

    def waiting(message = nil)
      code = @supplier&.dig("code")
      message ||= "In Moss angelegt, wartet auf die Kreditornummer (vorläufig „#{code || "?"}“)."
      @record.append(outcome: @content["outcome"], exchanges: exchanges,
        data: attempt_data.merge("last_code" => code, "message" => message))
      Result.new(outcome: "waiting", account: nil, message: message)
    end

    def attempt_data
      {"attempts" => @content["attempts"].to_i + 1, "last_attempt_at" => Time.now.utc.iso8601(3), "last_attempt_by" => @by}
    end

    def link_refund_account(account)
      return unless @content["origin"] == "deregistration"

      row = WsjrdpDeregistration.current_for(person.wsjrdp_deregistrations.to_a)
      return if row.nil? || row.refund_account_number.present?

      row.update!(refund_account: account, refund_account_link_meta: link_meta)
    end

    def link_meta = @link_meta ||= Fin::LinkMeta.manual(author_id: @content["actor_id"])

    def sync_context = Wsjrdp::Sync::Context.new(data: {}, now: Time.current, actor: @actor)

    def trace_headers = @content["trace_id"] ? {"moss-trace-id" => @content["trace_id"]} : {}

    def exchanges = @client ? @client.transcript.exchanges.drop(@exchanges_before.to_i) : []

    def client
      @client ||= Wsjrdp::Sync::MossApi.client(Wsjrdp::Sync::MossApi.credential(@content["account_key"]))
      @exchanges_before ||= @client.transcript.exchanges.size
      @client
    end
  end
end
