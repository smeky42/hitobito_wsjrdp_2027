# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The field formatters of the Kreditoren detail and its raw helper for the
# documented DATEV codes.
#
# The records here are unsaved wherever they can be, and every value is
# invented -- names, IBAN-like strings and numbers in this spec mean nothing.
describe Fin::PersonalAccountsHelper do
  let(:ctx) { Fin::AttrFormatContext.regular }

  def account(**attrs) = WsjrdpPersonalAccount.new(number: "700000", **attrs)

  # An account whose number a Moss supplier with these values owns.
  def owned(**attrs) = account(owner: MossSupplier.new(moss_supplier_uuid: SecureRandom.uuid, **attrs))

  describe "the page path" do
    def stored(number) = WsjrdpPersonalAccount.instantiate("id" => 5, "number" => number)

    it "takes the number when it fits a path segment, else the id" do
      aggregate_failures do
        expect(helper.personal_account_page_path(account)).to eq(personal_account_path("700000"))
        expect(helper.personal_account_page_path(stored("~a.b/c"))).to eq(personal_account_by_id_path(5))
        expect(helper.edit_personal_account_page_path(stored("~a"))).to eq(edit_personal_account_by_id_path(5))
      end
    end

    it "has none for an unsaved account whose number does not fit" do
      expect(helper.personal_account_page_path(account(number: "~a"))).to be_nil
    end
  end

  it "shows the status as its tinted icon and word" do
    doc = Nokogiri::HTML.fragment(helper.fin_format_wsjrdp_personal_account_status(account(status: "deleted")))

    expect(doc.at_css("span.number-status-deleted i.far.fa-circle")).to be_present
    expect(doc.text.squish).to include("Gelöscht")
  end

  describe "the address of the Moss supplier" do
    def address(**attrs) = helper.fin_format_wsjrdp_personal_account_moss_address(owned(**attrs))

    it "puts the whole Rechnungsadresse on one line" do
      expect(address(street: "Teststraße 1", address_second_line: "Hinterhaus",
        post_code: "12345", city: "Teststadt", country: "DE"))
        .to eq("Teststraße 1, Hinterhaus, 12345 Teststadt, DE")
    end

    it "leaves no separator behind for a part the record does not carry" do
      expect(address(street: "Teststraße 1", post_code: "12345", city: "Teststadt"))
        .to eq("Teststraße 1, 12345 Teststadt")
      expect(address(post_code: "12345", city: "Teststadt", country: "DE"))
        .to eq("12345 Teststadt, DE")
      expect(address(city: "Teststadt")).to eq("Teststadt")
      expect(address(post_code: "12345")).to eq("12345")
    end

    it "is blank without a single part or without a supplier" do
      expect(address).to be_nil
      expect(helper.fin_format_wsjrdp_personal_account_moss_address(account(street: "DATEV-Straße 1"))).to be_nil
    end
  end

  describe "the IBAN of the Moss supplier" do
    def iban(value) = helper.fin_format_wsjrdp_personal_account_moss_iban(owned(iban: value))

    it "groups it in blocks of four, whatever spaces it carried, and copies it without", :aggregate_failures do
      expect(Nokogiri::HTML.fragment(iban("XX11TEST0000000000")).text).to eq("XX11 TEST 0000 0000 00")
      grouped = Nokogiri::HTML.fragment(iban("XX11 TEST00 0000000000"))
      expect(grouped.text).to eq("XX11 TEST 0000 0000 0000")
      expect(grouped.at_css("a.fin-copy")["data-copy-to-clipboard"]).to eq("XX11TEST000000000000")
    end

    it "stays blank without an IBAN" do
      expect(iban(nil)).to be_nil
      expect(iban("")).to be_nil
    end
  end

  describe "the represented person" do
    it "hands the person to the finance association link" do
      person = Person.new(first_name: "Test", last_name: "Person")
      record = account(represented_person: person)
      expect(helper).to receive(:assoc_link_with_newtab).with(person).and_return("LINK")

      expect(helper.fin_format_wsjrdp_personal_account_represented_person(record)).to eq("LINK")
    end

    it "is blank for an account that stands for nobody" do
      expect(helper.fin_format_wsjrdp_personal_account_represented_person(account)).to be_nil
    end
  end

  describe "the defaults of the Moss supplier" do
    let(:expense_account) { MossExpenseAccount.create!(moss_expense_account_uuid: SecureRandom.uuid, code: "66500") }
    let(:item) do
      MossDimensionItem.create!(moss_dimension_item_uuid: SecureRandom.uuid,
        moss_dimension_uuid: MossDimension::COST_CENTER_UUID, code: "1000")
    end

    before do
      WsjrdpLedgerAccount.create!(number: "66500", name: "Testaufwand", moss_uuid: expense_account.moss_expense_account_uuid)
      WsjrdpCostCenter.create!(number: "1000", name: "Testkostenstelle", moss_uuid: item.moss_dimension_item_uuid)
    end

    it "shows the numbers the defaults own as linked code and name, and copies the code", :aggregate_failures do
      record = owned(default_expense_account_uuid: expense_account.moss_expense_account_uuid,
        default_cost_center_uuid: item.moss_dimension_item_uuid)
      ledger = Nokogiri::HTML.fragment(helper.fin_format_wsjrdp_personal_account_moss_default_ledger_account(record))
      cost_center = helper.fin_format_wsjrdp_personal_account_moss_default_cost_center(record)

      expect(ledger.text).to eq("66500 Testaufwand")
      expect(ledger.css("a[href='#{ledger_account_path("66500")}']").size).to eq(2)
      expect(ledger.at_css("a.fin-copy")["data-copy-to-clipboard"]).to eq("66500")
      expect(Nokogiri::HTML.fragment(cost_center).text).to eq("1000 Testkostenstelle")
    end

    it "is blank without a default or without a number the default owns" do
      record = owned(default_expense_account_uuid: SecureRandom.uuid)
      expect(helper.fin_format_wsjrdp_personal_account_moss_default_ledger_account(record)).to be_nil
      expect(helper.fin_format_wsjrdp_personal_account_moss_default_cost_center(record)).to be_nil
    end
  end

  describe "the aliases" do
    def value_of(attr, **attrs) = helper.fin_format_attr(account(**attrs), attr, ctx)

    it "lists the aliases one after the other" do
      expect(value_of(:aliases, aliases: ["Erster Alias", "Zweiter Alias"]).value)
        .to eq("Erster Alias, Zweiter Alias")
    end

    it "leaves an account without a single alias blank" do
      expect(value_of(:aliases, aliases: [])).to be_blank_value
      expect(value_of(:aliases, aliases: [""])).to be_blank_value
    end

    it "names the other accounts that go by an alias too" do
      WsjrdpLedgerAccount.create!(number: "66500", name: "Testaufwand")
      html = helper.fin_format_wsjrdp_personal_account_aliases(account(aliases: ["Neu", "testaufwand"]))

      expect(Nokogiri::HTML.fragment(html).text).to include("Sachkonto 66500")
    end
  end

  describe "the copyable values" do
    def copied(attr, record)
      html = helper.public_send(:"fin_format_wsjrdp_personal_account_#{attr}", record)
      Nokogiri::HTML.fragment(html).at_css("a.fin-copy")&.[]("data-copy-to-clipboard")
    end

    it "copies name, BIC and team as they stand", :aggregate_failures do
      expect(copied(:name, account(name: "Test Kreditor"))).to eq("Test Kreditor")
      expect(copied(:moss_bic, owned(bic: "TESTDEFF"))).to eq("TESTDEFF")
      expect(copied(:moss_default_team, owned(default_team: MossTeam.new(name: "Test Team")))).to eq("Test Team")
    end

    it "is blank without a value" do
      expect(helper.fin_format_wsjrdp_personal_account_moss_bic(owned)).to be_nil
    end
  end

  describe "the raw DATEV codes" do
    let(:datev_ctx) { ctx.with_raw_source(:other_datev_columns) }

    let(:record) do
      account(other_datev_columns: {"Adressattyp" => "2", "Zahlungsträger" => "7",
                                    "Kurzbezeichnung" => "TESTKRED", "IBAN-Nr. 1" => "XX11", "SWIFT-Code 1" => "TEST"})
    end

    def raw(key, context = datev_ctx)
      helper.fin_raw_format_other_wsjrdp_personal_account(record, key, context)
    end

    it "names the Adressattyp and the Zahlungsträger behind their codes", :aggregate_failures do
      expect(raw("Adressattyp")).to eq("2 Unternehmen")
      expect(raw("Zahlungsträger")).to eq("7 SEPA-Überweisung mit einer Rechnung")
    end

    it "leaves a code outside the table to the default formatting" do
      other = account(other_datev_columns: {"Adressattyp" => "5", "Zahlungsträger" => ""})
      expect(helper.fin_raw_format_other_wsjrdp_personal_account(other, "Adressattyp", datev_ctx))
        .to be_nil
      expect(helper.fin_raw_format_other_wsjrdp_personal_account(other, "Zahlungsträger",
        datev_ctx)).to be_nil
    end

    it "leaves every other DATEV key to the default formatting" do
      expect(raw("Kurzbezeichnung")).to be_nil
    end

    it "does not answer for an also: column" do
      expect(raw("Adressattyp", ctx)).to be_nil
    end

    it "names the bank slots, which the detail leaves out" do
      expect(helper.fin_personal_account_datev_bank_keys(record)).to eq(["IBAN-Nr. 1", "SWIFT-Code 1"])
    end
  end
end
