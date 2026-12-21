# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Deliberately standalone (no rails spec_helper): the reader is pure Ruby.
# Runs against any bundle with rspec, e.g. from the core app directory:
#
#   bundle exec rspec ../hitobito_wsjrdp_2027/spec/domain/wsjrdp/moss_csv_spec.rb
module Wsjrdp; end
require_relative "../../../app/domain/wsjrdp/moss_csv"
%w[decoder field kind kinds columns].each { |file| require_relative "../../../app/domain/wsjrdp/moss_csv/#{file}" }

describe Wsjrdp::MossCsv do
  def read(text) = described_class.read(text.b, filename: "users.csv")

  let(:english) { "name,status,email,phone,team,role\nErika Muster,ACTIVE,erika@example.org,,Küche,USER\n" }
  let(:german_header) do
    "Name;Status;E-Mail;Telefonnummer;Manager;Team;Abteilung;Team-Manager von;" \
      "Abteilungs-Manager von;Bankverbindung;Rolle;Kostenstelle"
  end
  let(:german_row) { "Jürgen Beispiel;INVITED;juergen@example.org;+49 30 1234;;Küche;;;;Ja;TEAMLEAD USER;" }

  describe "encoding" do
    it "strips a UTF-8 BOM" do
      result = read("\uFEFF#{english.gsub("\n", "\r\n")}")

      aggregate_failures do
        expect(result.encoding).to eq(:utf8_bom)
        expect(result.kind).to eq(:moss_users)
        expect(result.rows.first["role"]).to eq("USER")
      end
    end

    it "decodes other bytes as Windows-1252" do
      result = read("#{german_header}\r\n#{german_row}\r\n".encode("Windows-1252"))

      aggregate_failures do
        expect(result.encoding).to eq(:cp1252)
        expect(result.rows.first["name"]).to eq("Jürgen Beispiel")
      end
    end

    it "rejects a byte that Windows-1252 leaves undefined" do
      expect { read("name\n\x81\xE4".b) }.to raise_error(Wsjrdp::MossCsv::Error, /0x81/) { |error|
        expect(error.reason).to eq(:undefined_byte)
      }
    end

    it "rejects UTF-16" do
      expect { read("name\n".encode("UTF-16LE").b.prepend("\xFF\xFE".b)) }
        .to raise_error(Wsjrdp::MossCsv::Error) { |error| expect(error.reason).to eq(:utf16) }
    end
  end

  describe "delimiter" do
    it "takes the most frequent one of the header, ignoring quoted text" do
      comma = read(%(name,status,email,phone,team,"role;a;b;c;d;e"\n))
      semicolon = read(%(Name;"E-Mail, privat";Status\nA;"x, y";B\n))

      aggregate_failures do
        expect(comma.delimiter).to eq(",")
        expect(semicolon.delimiter).to eq(";")
        expect(semicolon.row_count).to eq(1)
      end
    end

    it "reads tabs" do
      expect(read(english.tr(",", "\t")).rows.first["email"]).to eq("erika@example.org")
    end

    it "rejects a header without any delimiter" do
      expect { read("Name\nErika\n") }.to raise_error(Wsjrdp::MossCsv::Error) { |error| expect(error.reason).to eq(:delimiter) }
    end
  end

  describe "users" do
    it "reads the English export" do
      result = read(english)

      aggregate_failures do
        expect(result.kind).to eq(:moss_users)
        expect(result.encoding).to eq(:utf8)
        expect(result.rows).to eq([{"name" => "Erika Muster", "status" => "ACTIVE", "email" => "erika@example.org",
                                    "phone" => "", "team" => "Küche", "role" => "USER"}])
        expect(result.ignored_columns).to eq([])
      end
    end

    it "reads the German export with its bank account column" do
      result = read("#{german_header}\n #{german_row} \n")

      aggregate_failures do
        expect(result.rows.first).to include("name" => "Jürgen Beispiel", "role" => "TEAMLEAD USER",
          "bank_account" => "Ja")
        expect(result.ignored_columns).to eq(["Manager", "Abteilung", "Team-Manager von",
          "Abteilungs-Manager von", "Kostenstelle"])
      end
    end
  end

  it "reads the supplier export and keeps its columns without a field" do
    result = read("Supplier Name,Supplier Number,IBAN,Status,Type,Account Holder Name,Verifier\n" \
      "Verein,700043,,ACTIVE,COMPANY,Verein e.V.,\n")

    aggregate_failures do
      expect(result.kind).to eq(:moss_suppliers)
      expect(result.rows).to eq([{"name" => "Verein", "number" => "700043", "iban" => "", "status" => "ACTIVE",
                                  "type" => "COMPANY", "account_holder_name" => "Verein e.V.",
                                  "other_columns" => {"Verifier" => ""}}])
      expect(result.ignored_columns).to eq([])
    end
  end

  it "tells the cost center, cost carrier and expense account exports apart" do
    kinds = ["Cost Center Number,Cost Center Name,Status,Manager", "Cost Carrier Number,Cost Carrier Name,Status,Manager",
      "Name,Expense Account - Number,Category,Status"].map { |header| read("#{header}\n1,2,3,4\n").kind }

    expect(kinds).to eq(%i[moss_cost_centers moss_cost_carriers moss_expense_accounts])
  end

  it "gives an unknown file no kind and no rows, but counts its rows" do
    result = read("Zeilennummer;Letzten vier Ziffern;Karteninhaber\n1;1234;Erika Muster\n")

    aggregate_failures do
      expect(result.kind).to be_nil
      expect(result.rows).to eq([])
      expect(result.row_count).to eq(1)
    end
  end

  it "takes a file without a required column as unknown" do
    expect(read("name,status,email,phone,team\nA,B,C,D,E\n").kind).to be_nil
  end

  it "keeps the first of duplicate columns and reports the duplicate" do
    result = read("name,status,email,phone,team,role,email,Extra,Extra\nA,B,first,D,E,F,second,x,y\n")

    aggregate_failures do
      expect(result.rows.first["email"]).to eq("first")
      expect(result.duplicate_columns).to eq(["email", "Extra"])
      expect(result.ignored_columns).to eq(["Extra"])
    end
  end

  it "rejects an empty file as having no header" do
    expect { read(" \n\n") }.to raise_error(Wsjrdp::MossCsv::Error) { |error| expect(error.reason).to eq(:empty) }
  end

  it "reads lines that end with a lone carriage return" do
    expect(read(english.tr("\n", "\r")).rows.first["name"]).to eq("Erika Muster")
  end

  it "skips empty lines" do
    expect(read("\n#{english}\n,,,,,\r\n\n").row_count).to eq(1)
  end
end
