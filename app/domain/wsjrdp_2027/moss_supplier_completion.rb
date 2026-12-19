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

    # Ends the person's open attempt, if any, once an active account is linked
    # to the person; writes nothing otherwise.
    def self.complete_open(person, actor:)
      return unless WsjrdpPersonalAccount.representing(person).active.exists?

      record = MossWriteRecord.open_for(person, MossSupplierCreation::ACTION) or return
      new(record, actor: actor, by: "page", read: false).call
    end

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
      @found_by, account = account_found
      account ? created(account) : waiting
    rescue Wsjrdp::Moss::Error, Wsjrdp::Credentials::Error => e
      waiting("Nachlesen in Moss gescheitert: #{e.message}")
    end

    def person = @person ||= ::Person.find(@content["person_id"])

    def supplier_id = @content["supplier_id"]

    def account_of(content) = content["account_number"] && WsjrdpPersonalAccount.find_by(number: content["account_number"])

    def account_found
      if (account = existing_account) then ["moss_id", account]
      elsif (account = linked_account) then ["link", account]
      elsif (account = replacement_account) then ["name", account]
      elsif (account = stored_account) then ["read", account]
      end
    end

    def existing_account = WsjrdpPersonalAccount.find_by(moss_uuid: supplier_id)

    def linked_account = WsjrdpPersonalAccount.representing(person).active.first

    # Setting the number by hand in Moss replaces the supplier with a copy
    # under another id, which arrives after the attempt started. The copy
    # keeps the name; the IBAN decides between several.
    def replacement_account
      named = WsjrdpPersonalAccount.active.where(name: sent_name, represented_person_id: [nil, person.id])
        .where(created_at: Time.zone.parse(@content["started_at"].to_s)..).order(:number)
        .reject { |account| account.denied_represented_person_ids.include?(person.id) }
      iban = sent_iban
      with_iban = iban ? named.select { |account| Fin::PersonalAccountPersonLinks.normalized_iban(account.iban) == iban } : []
      return with_iban.first if with_iban.one?
      return named.first if named.one?

      @hint = replacement_hint(named) if named.many?
      nil
    end

    def replacement_hint(accounts)
      "Mehrere aktive Kreditoren „#{sent_name}“ (#{accounts.map(&:number).join(", ")}); einen davon mit der " \
        "Person verknüpfen."
    end

    def sent_name = @content.dig("body", "name") || RefundCreditor.new(person).name

    def sent_iban = Fin::PersonalAccountPersonLinks.normalized_iban(@content.dig("body", "iban"))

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
        "account_number" => account.number, "completed_by" => @by, "found_by" => @found_by, "supplier" => @supplier || @content["supplier"],
        "message" => message
      ))
      Result.new(outcome: "created", account: account, message: message)
    end

    def waiting(message = nil)
      code = @supplier&.dig("code")
      message ||= @hint || "In Moss angelegt, wartet auf die Kreditornummer (vorläufig „#{code || "?"}“)."
      @record.append(outcome: @content["outcome"], exchanges: exchanges,
        data: attempt_data.merge("last_code" => code, "message" => message, "hint" => @hint))
      Result.new(outcome: "waiting", account: nil, message: message)
    end

    def attempt_data
      {"attempts" => @content["attempts"].to_i + 1, "last_attempt_at" => Time.now.utc.iso8601(3), "last_attempt_by" => @by}
    end

    def link_refund_account(account)
      return unless @content["origin"] == "deregistration"

      row = WsjrdpDeregistration.current_for(person.wsjrdp_deregistrations.to_a)
      return if row.nil? || row.refund_account_number.present? || row.fixed?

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
