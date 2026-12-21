# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# The supplier list of the Moss CSV source, read from a file and planned
# and applied. The data is made up.
describe Wsjrdp::Sync::MossCsv::Suppliers do
  let(:context) { Wsjrdp::Sync::Context.new(data: {}, now: Time.current, actor: people(:cmt_leader)) }
  let(:header) { "Supplier Name,Supplier Number,Status,Type,Account Holder Name,IBAN,Vat ID,Verifier,VAT Name\n" }

  def supplier(uuid, code, status = "ACTIVE", **attributes)
    MossSupplier.create!(moss_supplier_uuid: "5a000000-0000-4000-8000-#{uuid.rjust(12, "0")}", code: code,
      moss_status: status, **attributes)
  end

  def plan_and_apply(csv)
    part = described_class.new(context)
    plan = part.plan("rows" => Wsjrdp::MossCsv.read(header + csv, filename: "suppliers.csv").rows)
    part.apply({}, plan)
    part.applied
    plan
  end

  it "writes the one live supplier of a code, adds none and skips a code with several or no live supplier" do
    account = WsjrdpPersonalAccount.create!(number: "700043", name: "Verein Stuttgart")
    written = supplier("1", "700043", name: "Verein", iban: "DE02120300000000202051", vat_id: "DE1",
      other_moss_columns: {"Verifier" => "Alt", "VAT Name" => "Vorsteuer", "From API" => "x"})
    deleted = supplier("2", "700043", "DELETED", name: "Verein alt")
    %w[3 4].each { |uuid| supplier(uuid, "700077") }
    supplier("5", "700088", moss_removed_at: Time.current)
    plan = nil
    csv = <<~CSV
      Verein Stuttgart,700043 ,ACTIVE,COMPANY,Verein e.V.,DE89370400440532013000,,Neu,
      Verein Doppelt,700043,ACTIVE,COMPANY,Anders,,,,
      Zweimal,700077,ACTIVE,COMPANY,Zweimal,,,,
      Entfernt,700088,ACTIVE,COMPANY,Entfernt,,,,
      Ohne Code,,ACTIVE,COMPANY,Ohne,,,,
    CSV
    allow(Wsjrdp2027::MossWriteRecord).to receive(:open).and_call_original

    expect { plan = plan_and_apply(csv) }.not_to change(MossSupplier, :count)

    aggregate_failures do
      expect(Wsjrdp::Sync::MossCsv.parts_for([:moss_suppliers])).to eq([described_class])
      expect(plan.warnings.to_h { |notice| [notice.code, notice.keys] }).to eq(
        "csv_no_record" => %w[700088 Ohne\ Code], "csv_several_records" => ["700077"], "csv_duplicate_code" => ["700043"]
      )
      expect(described_class.lock_keys).to eq([Wsjrdp::Sync::MossApi::Suppliers.key, described_class.key])
      expect(written.reload).to have_attributes(name: "Verein Stuttgart", account_holder_name: "Verein e.V.",
        supplier_type: "COMPANY", iban: "DE89370400440532013000", vat_id: "DE1", moss_status: "ACTIVE",
        other_moss_columns: {"Verifier" => "Neu", "From API" => "x"})
      expect(deleted.reload).to have_attributes(name: "Verein alt", account_holder_name: nil)
      expect(account.reload).to have_attributes(name: "Verein Stuttgart", moss_uuid: nil)
      expect(Wsjrdp2027::MossWriteRecord).to have_received(:open).with(Wsjrdp2027::MossSupplierCreation::ACTION)
    end
  end
end
