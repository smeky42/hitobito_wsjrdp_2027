# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe WsjrdpMailTemplate do
  def template(**attributes)
    described_class.new(name: "x", key: "spec_mail", subject: "Hallo {{ person.first_name }}", text_body: "Text", **attributes)
  end

  def errors_of(record) = record.tap(&:validate).errors.details.transform_values { |details| details.pluck(:error) }

  it "takes a text mail and cleans the addresses", :aggregate_failures do
    mail = template(from: "Team <team@example.org>", sent_mailbox: "none", extra_to: ["", " a@example.org ", "a@example.org"])

    expect(mail).to be_valid
    expect(mail.extra_to).to eq(["a@example.org"])
  end

  it "needs a key that is unique in its namespace", :aggregate_failures do
    template.save!

    expect(errors_of(template)).to eq(key: [:taken])
    expect(template(namespace: "other")).to be_valid
  end

  it "refuses body kinds that cannot be sent yet" do
    expect(errors_of(template(body_kind: "html", html_body: "<p>x</p>"))).to eq(body_kind: [:inclusion])
  end

  it "refuses what no mail can be made from" do
    broken = template(subject: "{% if x %}", text_body: " ", from: "nobody", extra_cc: ["x"], attachments: ["other"])

    expect(errors_of(broken).keys).to match_array(%i[subject text_body from extra_cc attachments])
  end

  it "names the text blocks that do not exist, but is valid", :aggregate_failures do
    mail = template(text_body: "{% render 'spec_none' %}")

    expect(mail).to be_valid
    expect(mail.missing_names).to eq(["texts/spec_none"])
  end

  it "keeps the text blocks it renders" do
    block = WsjrdpTextBlock.create!(name: "x", key: "spec_one", body: "one")
    mail = template(text_body: "{% render 'spec_one' %}").tap(&:save!)

    expect(block.used_by).to eq([mail])
  end

  it "keeps its signature", :aggregate_failures do
    block = WsjrdpTextBlock.create!(name: "x", namespace: "signature", key: "person:#{people(:cmt_leader).id}")
    mail = template(signature_kind: block.full_name).tap(&:save!)

    expect(block.used_by).to eq([mail])
    expect(mail.missing_names).to be_empty
  end

  it "names a signature that does not exist, but not that of the sending person", :aggregate_failures do
    expect(template(signature_kind: "signature/none").missing_names).to eq(["signature/none"])
    expect(template(signature_kind: ":sending_person").missing_names).to be_empty
    expect(errors_of(template(signature_kind: "none"))).to eq(signature_kind: [:invalid])
  end
end
