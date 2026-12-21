# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027
  # The bank details of a personal account, of the person it stands for and
  # of the refund on the person's current deregistration, and what a choice
  # of one source per field writes into the person or the deregistration.
  #
  #   sources = Wsjrdp2027::BankDetailSources.new(account, person)
  #   sources.attributes_for("person", "iban" => "personal_account")  # => {sepa_iban: "DE02..."}
  class BankDetailSources
    FIELDS = %w[account_holder iban bic address].freeze
    TARGETS = {
      "person" => {"account_holder" => :sepa_name, "iban" => :sepa_iban, "bic" => :sepa_bic,
                   "address" => :sepa_address},
      "deregistration" => {"account_holder" => :deregistration_refund_account_holder,
                           "iban" => :deregistration_refund_iban, "bic" => :deregistration_refund_bic,
                           "address" => :deregistration_refund_sepa_address}
    }.freeze
    ADDRESS_ROWS = PersonalAccountBankDeviations::ADDRESS_FIELDS
    PANEL_TARGET = /\Abank_takeover_[a-z0-9]+\z/

    attr_reader :account, :person

    def self.picks(params) = params.fetch(:pick, {}).permit(*FIELDS).to_h

    def self.panel_target(target, fallback) = target.to_s.match?(PANEL_TARGET) ? target : fallback

    def initialize(account, person)
      @account = account
      @person = person
    end

    def refund_stored? = snapshot.refund_stored?

    # Why the deregistration's bank details may not change now; nil if they
    # may. A document already made shows them.
    def refund_lock
      deregistration = person.deregistration
      if deregistration.nil? then :missing
      elsif deregistration.fixed? then :fixed
      elsif person.deregistration_form_created_date.present? then :form_created
      elsif person.deregistration_receipt_created_date.present? then :receipt_created
      end
    end

    def columns = ["personal_account", "person", ("deregistration" if person.deregistration)].compact

    def self.field_group(row) = ADDRESS_ROWS.include?(row) ? "address" : row.to_s

    # The columns a value may be taken from: not an account without a usable
    # Moss supplier.
    def choice_sources = account.usable_supplier? ? columns : columns - ["personal_account"]

    # The fields in which those sources differ, so one has to be chosen.
    def choice_fields
      FIELDS.select { |field| choice_sources.map { |source| comparable_value(source, field) }.uniq.size > 1 }
    end

    # The same key the save compares by.
    def comparable_value(source, field) = comparable(values(source)[field], field)

    # Whether the person's bank account differs from the bank details stored
    # on the deregistration in this comparison row.
    def person_differs_from_refund?(row)
      refund_stored? && comparable(rows("person")[row], row) != comparable(rows("deregistration")[row], row)
    end

    # The comparison rows of a source, by field, the address in three parts.
    def rows(source)
      case source
      when "personal_account" then PersonalAccountBankDeviations.actual(account)
      when "person" then PersonalAccountBankDeviations.expected(person)
      when "deregistration" then PersonalAccountBankDeviations.expected(refund_sepa)
      end
    end

    # The four values a source gives, the address as one line.
    def values(source)
      sepa = case source
      when "personal_account" then personal_account_sepa
      when "person" then person
      when "deregistration" then refund_sepa
      end
      {"account_holder" => sepa.sepa_name.to_s.strip, "iban" => compact(sepa.sepa_iban),
       "bic" => compact(sepa.sepa_bic), "address" => sepa.sepa_address.to_s.squish}
    end

    # What a target holds after the save: a pick that compares equal keeps the
    # stored value.
    def values_after(target, picks)
      current = values(target)
      current.merge(picked(picks).select { |field, value| changed?(field, current[field], value) })
    end

    def changed?(field, before, after) = comparable(before, field) != comparable(after, field)

    # The attributes a target gets from the chosen sources: only fields whose
    # source is another one and gives a value. The deregistration gets all four
    # values, the others as they stand, so every refund key is written.
    def attributes_for(target, picks)
      current = values(target)
      chosen = picked(picks).reject { |field, value| picks[field].to_s == target || !changed?(field, current[field], value) }
      return {} if chosen.empty?

      chosen = values("deregistration").merge(chosen) if target == "deregistration"
      chosen.transform_keys { |field| TARGETS.fetch(target).fetch(field) }
    end

    private

    # Field => value of the chosen source, without blanks and sources not offered.
    def picked(picks)
      FIELDS.each_with_object({}) do |field, result|
        source = picks[field].to_s
        next unless choice_sources.include?(source)

        value = values(source)[field]
        result[field] = value if value.present?
      end
    end

    # The refund details as they stand: stored on the deregistration, else the
    # person's.
    def refund_sepa = snapshot.sepa

    def personal_account_sepa
      parts = rows("personal_account")
      code = SepaAccount::COUNTRIES[account.bank_details&.country.to_s.downcase]
      country = (code unless code.nil? || code == "DE" || parts.values_at(*ADDRESS_ROWS).all?(&:blank?))
      address = [parts[:street_and_number], [parts[:zip_code], parts[:town]].compact_blank.join(" "), country]
      DeregistrationSnapshot::Sepa.new(sepa_name: parts[:account_holder], sepa_iban: parts[:iban],
        sepa_bic: parts[:bic], sepa_address: address.compact_blank.join(", "))
    end

    def compact(value) = value.to_s.gsub(/\s+/, "").upcase

    def comparable(value, field)
      return PersonalAccountBankDeviations.line_key(value.to_s) if field.to_s == "address"

      PersonalAccountBankDeviations.comparable(value, field.to_sym)
    end

    def snapshot = @snapshot ||= DeregistrationSnapshot.for(person)
  end
end
