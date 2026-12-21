# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp2027
  # Where a personal account's bank details differ from a reference account
  # (a person, or the account captured with a deregistration): each field
  # with the reference value. A field the reference leaves empty is not
  # compared.
  #
  #   Wsjrdp2027::PersonalAccountBankDeviations.of(account, person)  # => {iban: "DE02..."}
  module PersonalAccountBankDeviations
    module_function

    # The fields in which a personal account differs from the account the
    # person's refund goes to: the one stored on the current deregistration,
    # else the person's bank account. None without a usable Moss supplier.
    def for_refund(account, person)
      return {} unless account.usable_supplier?

      of(account, DeregistrationSnapshot.for(person).sepa)
    end

    ADDRESS_FIELDS = %i[street_and_number zip_code town].freeze

    def of(account, bank)
      values = actual(account)
      wanted = expected(bank)
      wanted.reject do |field, value|
        value.blank? || comparable(value, field) == comparable(values[field], field) ||
          (ADDRESS_FIELDS.include?(field) && same_address?(wanted, values))
      end
    end

    # Street, zip code and town as one address line reads them back, so that
    # "12345 Berlin" equals the same parts in separate fields and "A-1010"
    # equals "1010".
    def same_address?(one, other) = address_key(one) == address_key(other)

    def address_key(parts)
      street, zip, town = parts.values_at(*ADDRESS_FIELDS)
      line_key([street, [zip, town].compact_blank.join(" ")].compact_blank.join(", "))
    end

    # Each part on its own, so a digit cannot move between street and zip code.
    def line_key(line)
      SepaAccount.address_parts(DeregistrationSnapshot::Sepa.new(sepa_address: line)).map { |part| comparable(part) }.join("|")
    end

    # The bank details of the account's Moss supplier; all blank without one.
    def actual(account)
      bank = account.bank_details
      {account_holder: bank&.account_holder_name, iban: bank&.iban, bic: bank&.bic,
       street_and_number: bank&.street, zip_code: bank&.post_code, town: bank&.city}
    end

    def expected(bank)
      street, zip, town = SepaAccount.address_parts(bank)
      {account_holder: SepaAccount.account_holder(bank), iban: SepaAccount.iban(bank), bic: SepaAccount.bic(bank),
       street_and_number: street, zip_code: zip, town: town}
    end

    # Letters and digits only, the letters as a SEPA message carries them:
    # "Jörg Hédiard" is sent as "Joerg Hediard". A BIC with the branch code XXX
    # is its first eight characters.
    def comparable(value, field = nil)
      text = SepaText.transliterate(value.to_s).downcase.gsub(/[^a-z0-9]/, "")
      (field == :bic && text.length == 11) ? text.delete_suffix("xxx") : text
    end
  end
end
