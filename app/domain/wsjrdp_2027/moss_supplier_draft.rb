# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027
  # The Moss call that creates a person's creditor (POST v1/suppliers), as
  # the form has it: the refund creditor's name and defaults, the bank
  # account, address, ledger account, cost center and team, the defaults as
  # the Moss ids of the synchronised master data.
  # Wsjrdp2027::MossSupplierCreation sends it.
  #
  # The form starts from the page it is opened on: the Beitrag page takes the
  # person's current bank account and cost center 8000, the Abmeldung page
  # the refund account and cost center 8010. Ledger account, cost center and
  # team may be any of the master data; the sphere is fixed.
  #
  #   draft = Wsjrdp2027::MossSupplierDraft.new(person, actor: login_person, origin: "fee", values: params)
  #   draft.body       # the JSON body
  #   draft.checks     # what is wrong or uncertain, by field
  #   draft.form       # the form, the blocking checks on its fields
  class MossSupplierDraft
    PATH = "v1/suppliers"
    SCOPE = Wsjrdp::Moss::Client::WRITE
    PAYMENT_METHOD = "SEPA"
    CURRENCY = "EUR"
    ORIGINS = %w[fee deregistration].freeze
    FIELDS = MossSupplierForm::FIELDS
    ADDRESS_FIELDS = %w[street_and_number zip_code town country].freeze
    # The form field the body key of a Moss error's pointer ("#/address.city") belongs to.
    POINTER_FIELDS = {"iban" => "iban", "bic" => "bic", "defaultExpenseAccountId" => "ledger_account",
                      "defaultCostCenterId" => "cost_center", "defaultTeamId" => "team",
                      "address.streetAddress" => "street_and_number", "address.postCode" => "zip_code",
                      "address.city" => "town", "address.country" => "country"}.freeze
    # One thing wrong or uncertain, on a form field or on the whole (:base);
    # a blocking one stops the call.
    Check = Data.define(:field, :message, :blocking)
    REFUND_COST_CENTERS = [RefundCreditor::COST_CENTER, RefundCreditor::COST_CENTER_ALTERNATIVE]
      .map { |label| label.split.first }.freeze

    # What Moss lets a creditor's defaults be: numbers whose owner is active
    # in Moss.
    def self.ledger_accounts
      WsjrdpLedgerAccount.joins(:owner).merge(MossExpenseAccount.in_moss.where(moss_status: "ACTIVE")).order(:number)
    end

    def self.cost_centers
      WsjrdpCostCenter.joins(:owner).merge(MossDimensionItem.in_moss.where(moss_status: "ACTIVE")).order(:number)
    end

    def self.teams = MossTeam.active.in_moss.order(:name)

    attr_reader :creditor, :origin, :trace_id

    # actor: the person who logged in, also while impersonating another.
    def initialize(person, actor:, origin:, values: {})
      raise ArgumentError, "unknown origin #{origin}" unless ORIGINS.include?(origin)

      @person = person
      @creditor = RefundCreditor.new(person)
      @actor = actor
      @origin = origin
      @values = defaults.merge(values.to_h.stringify_keys.slice(*FIELDS).transform_values { |value| value.to_s.strip })
      @trace_id = SecureRandom.hex(16)
    end

    def value(field) = @values.fetch(field)

    # The form with its values, the blocking checks and Moss's errors
    # (Wsjrdp::Moss::Error::Problem) on the fields they name.
    def form(moss_problems: [])
      MossSupplierForm.new(@values).tap do |form|
        checks.select(&:blocking).each { |check| form.errors.add(check.field, check.message) }
        moss_problems.each { |problem| form.errors.add(field_for(problem.pointer), problem.detail || problem.title) }
      end
    end

    def blocking? = checks.any?(&:blocking)

    def warnings = checks.reject(&:blocking).map(&:message)

    def checks
      [(Check.new(:iban, "fehlt", true) if value("iban").blank?),
        (Check.new(:country, "ist kein ISO-Code wie DE", true) unless value("country").match?(/\A[A-Z]{2}\z/)),
        (Check.new(:ledger_account, "ist in Moss nicht wählbar", true) unless expense_account),
        (Check.new(:cost_center, "ist in Moss nicht wählbar", true) unless cost_center),
        (Check.new(:team, "fehlt", true) unless team),
        (Check.new(:base, "Sphäre #{RefundCreditor::SPHERE} hat keine Moss-ID", true) unless cost_carrier&.moss_uuid),
        (Check.new(:base, "Adresse unsicher gelesen aus „#{bank.sepa_address}“", false) if address_uncertain?)].compact
    end

    # What the form was filled from, for its head.
    def prefill_note
      holder = account_holder.presence || "ohne Kontoinhaber*in"
      "Vorbelegt aus #{bank_source} (#{holder}, IBAN #{defaults["iban"].presence || "keine"}); " \
        "Sachkonto #{default_label("ledger_account")}, Kostenstelle #{default_label("cost_center")} und " \
        "Team #{default_label("team")}: Standard für Rückzahlungs-Kreditoren " \
        "#{deregistration? ? "nach einer Abmeldung" : "auf der Beitragsseite"}."
    end

    # The two refund cost centers, the page's own first.
    def preferred_cost_centers = [defaults["cost_center"], *REFUND_COST_CENTERS].uniq

    # What the form starts with.
    def defaults
      @defaults ||= {
        "iban" => SepaAccount.iban(bank), "bic" => SepaAccount.bic(bank),
        "street_and_number" => SepaAccount.street_and_number(bank), "zip_code" => SepaAccount.zip_code(bank),
        "town" => SepaAccount.town(bank),
        "country" => SepaAccount.address_country_code(bank) || RefundCreditor::DEFAULT_COUNTRY,
        "ledger_account" => number_of(RefundCreditor::LEDGER_ACCOUNT),
        "cost_center" => number_of(deregistration? ? RefundCreditor::COST_CENTER : RefundCreditor::COST_CENTER_ALTERNATIVE),
        "team" => MossTeam.find_by(name: RefundCreditor::TEAM)&.moss_team_uuid.to_s
      }
    end

    # Moss takes no account holder; the form names the one it would need.
    def account_holder = SepaAccount.account_holder(bank)

    def headers = {"moss-trace-id" => trace_id}

    def body
      {externalUserId: @actor.id.to_s, name: creditor.name, status: "ACTIVE", defaultPaymentMethod: PAYMENT_METHOD,
       currency: CURRENCY, iban: compact_code(value("iban")), bic: compact_code(value("bic")),
       defaultExpenseAccountId: expense_account&.moss_uuid, defaultCostCenterId: cost_center&.moss_uuid,
       defaultCostCarrierId: cost_carrier&.moss_uuid, defaultTeamId: team&.moss_team_uuid,
       address: address.presence}.compact
    end

    # The moss_api account with scope write the call would use; nil when
    # there is none.
    def account_key
      return @account_key if defined?(@account_key)

      @account_key = Wsjrdp::Sync::MossApi.account_keys.find do |key|
        Wsjrdp::Moss.grants?(Wsjrdp::Sync::MossApi.credential(key)[:scope], SCOPE)
      end
    end

    # Where the bank data comes from: the person's current account, or on the
    # Abmeldung page what the refund was captured with.
    def bank_source
      return "Kontoverbindung der Person" unless deregistration? && DeregistrationSnapshot.for(@person).refund_stored?

      "Rückzahlungskonto der Abmeldung"
    end

    private

    def deregistration? = origin == "deregistration"

    def bank = @bank ||= deregistration? ? creditor.sepa : @person

    def compact_code(text) = text.gsub(/\s+/, "").upcase.presence

    def address
      {streetAddress: value("street_and_number").presence, postCode: value("zip_code").presence,
       city: value("town").presence, country: value("country").presence}.compact
    end

    def changed?(field) = value(field) != defaults.fetch(field)

    def address_changed? = ADDRESS_FIELDS.any? { |field| changed?(field) }

    def address_uncertain? = !address_changed? && SepaAccount.address_notes(bank).any?

    def default_label(field)
      case field
      when "team" then RefundCreditor::TEAM
      when "ledger_account" then WsjrdpLedgerAccount.find_by(number: defaults[field])&.to_s || defaults[field]
      when "cost_center" then WsjrdpCostCenter.find_by(number: defaults[field])&.to_s || defaults[field]
      else defaults[field]
      end
    end

    def field_for(pointer) = POINTER_FIELDS.fetch(pointer.to_s.delete_prefix("#/"), "base").to_sym

    def expense_account = @expense_account ||= self.class.ledger_accounts.find_by(number: value("ledger_account"))

    def cost_center = @cost_center ||= self.class.cost_centers.find_by(number: value("cost_center"))

    def cost_carrier = @cost_carrier ||= WsjrdpSphere.find_by(number: number_of(RefundCreditor::SPHERE))

    def team = @team ||= value("team").presence && self.class.teams.find_by(moss_team_uuid: value("team"))

    # "41030 Teilnehmendenbeiträge" -> "41030"
    def number_of(label) = label.to_s.split.first
  end
end
