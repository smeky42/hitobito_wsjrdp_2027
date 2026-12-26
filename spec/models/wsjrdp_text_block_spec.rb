# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe WsjrdpTextBlock do
  let(:person) { people(:cmt_leader) }

  def create_block(key, body = "text", **attributes)
    described_class.create!(name: key, key: key, body: body, format: "liquid", **attributes)
  end

  def errors_of(block) = block.tap(&:validate).errors.details.transform_values { |details| details.pluck(:error) }

  it "finds a text by its name", :aggregate_failures do
    block = create_block("spec_one")

    expect(described_class.lookup("spec_one")).to eq(block)
    expect(described_class.lookup("texts/spec_one")).to eq(block)
    expect(described_class.lookup("other/spec_one")).to be_nil
  end

  it "takes the person from the key and lists the signatures of people last", :aggregate_failures do
    own = create_block("person:#{person.id}", namespace: "signature")
    general = create_block("z_team", namespace: "signature")

    expect(own.person).to eq(person)
    expect(described_class.signature_of(person)).to eq(own)
    expect(described_class.signatures).to eq([general, own])
  end

  it "keeps the signature of a deleted person, but takes no new one", :aggregate_failures do
    own = create_block("person:#{person.id}", namespace: "signature")
    allow(Person).to receive(:find_by).and_return(nil)

    expect(own).to be_valid
    expect(errors_of(described_class.new(name: "x", key: "person:1"))).to eq(key: [:no_person])
  end

  it "refuses a second text of the same name, also for a person" do
    create_block("spec_one")

    expect(errors_of(described_class.new(name: "x", key: "spec_one", person: person))).to eq(key: [:taken])
  end

  it "refuses a body that cannot render, but takes it as a plain text", :aggregate_failures do
    block = described_class.new(name: "x", key: "spec_one", format: "liquid", body: "{% if x %}")
    expect(errors_of(block).keys).to eq([:body])

    block.format = "plain"
    expect(block).to be_valid
    expect(Wsjrdp::LiquidTemplate.render(block.liquid_source)).to eq("{% if x %}")
  end

  it "names the texts that do not exist, but can be saved", :aggregate_failures do
    block = create_block("spec_one", "{% if x %}{% render 'spec_none' %}{% endif %}{% render 'spec_one' %}")

    expect(block.missing_names).to eq(["texts/spec_none"])
  end

  it "gives a problem for texts that render each other" do
    create_block("spec_one")
    create_block("spec_two", "{% render 'spec_one' %}")
    described_class.lookup("spec_one").update!(body: "{% render 'spec_two' %}")
    library = Class.new { def read_template_file(name) = WsjrdpTextBlock.lookup(name).liquid_source }.new

    expect(Wsjrdp::LiquidTemplate.problems("{% render 'spec_one' %}", {}, library)).to include(/Nesting too deep/)
  end

  it "keeps the name of a text in use and does not delete it", :aggregate_failures do
    one = create_block("spec_one")
    create_block("spec_two", "{% render 'texts/spec_one' %}")
    one.key = "spec_three"

    expect(errors_of(one)).to eq(key: [:used])
    expect(one.reload.destroy).to be(false)
  end
end
