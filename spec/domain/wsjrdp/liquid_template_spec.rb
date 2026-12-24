# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# Standalone: needs neither the app nor a database.
require "date"
module Wsjrdp; end

module Wsjrdp::LiquidTemplate; end
require_relative "../../../app/domain/wsjrdp/date_input"
require_relative "../../../app/domain/wsjrdp/liquid_template/filters"
require_relative "../../../app/domain/wsjrdp/liquid_template"

RSpec.describe Wsjrdp::LiquidTemplate do
  it "renders loops, conditions and assignments like the scripts' Jinja templates" do
    source = <<~LIQUID.chomp
      {% for name in d.contract_names %}Hallo {{ name }}{% unless forloop.last %}, {% endunless %}{% endfor %},
      {% assign n = d.contract_names | size %}{% if n > 1 %}kommt{% else %}kommst{% endif %}{% if d.status == "deregistered" %} vermerkt{% endif %}
    LIQUID

    text = described_class.render(source, d: {contract_names: %w[Anna Ben], status: :deregistered})

    expect(text).to eq("Hallo Anna, Hallo Ben,\nkommt vermerkt")
  end

  it "applies the German filters of the scripts" do
    source = "{{ c | format_cents_as_eur_de }}|{{ e | format_eur_as_eur_de: zero_cents: ',00', space: ' ' }}|" \
      "{{ -5 | format_cents_as_eur_de }}|{{ d | date_de }}|{{ d | month_year_de }}|{{ 3 | month_de }}|" \
      "{{ d | short_month_year_de }}|{{ i | format_iban }}|{{ blank | date_de }}"

    text = described_class.render(source, c: 144_000, e: "1234.5", d: Date.new(2027, 1, 4),
      i: "DE02 1203 0000 0000 2020 51", blank: nil)

    expect(text).to eq("1.440,—\u00A0€|1.234,50 €|-0,05\u00A0€|04.01.2027|Januar 2027|März|Jan 27|" \
      "DE02**************2051|")
  end

  it "reports every unknown variable, unknown filter and bad value as a problem with its line" do
    problems = described_class.problems("{{ missing }}\n{{ 1 | nope }}\n{{ 'x' | date_de }} {{ 'x' | format_eur_as_eur_de }}")

    expect(problems).to eq([
      "Liquid error (line 1): undefined variable missing",
      "Liquid error (line 2): undefined filter nope",
      "Liquid error (line 3): not a date: \"x\"",
      "Liquid error (line 3): not an amount: \"x\""
    ])
  end

  it "refuses an object that is no plain value, also inside a list" do
    expect { described_class.render("", people: [Struct.new(:password).new("made-up")]) }
      .to raise_error(ArgumentError, /assigns\.people\[\] is a/)
  end

  it "masks an IBAN with any kind of white space" do
    expect(described_class.render("{{ i | format_iban }}", i: "\u00A0de02 120300000000202051\n")).to eq("DE02**************2051")
  end

  it "groups and rounds euro amounts, without a sign for a negative zero" do
    source = "{% for eur in amounts %}{{ eur | format_eur_as_eur_de: space: ' ' }}|{% endfor %}"

    text = described_class.render(source, amounts: [1_234_567.891, "0.005", -999.995, -0.004, 0])

    expect(text).to eq("1.234.567,89 €|0,01 €|-1.000,— €|0,— €|0,— €|")
  end

  it "leaves out the cents and the space of a euro amount when the options are empty" do
    source = "{{ 144000 | format_cents_as_eur_de: zero_cents: '', space: '' }}|{{ 12.5 | format_eur_as_eur_de: zero_cents: '', space: '' }}"

    expect(described_class.render(source)).to eq("1.440€|12,50€")
  end

  it "reports a misspelled, an unnamed and a nil option of the euro filters" do
    problems = described_class.problems("{{ 1 | format_eur_as_eur_de: zero_cent: ',00' }}\n{{ 1 | format_cents_as_eur_de: ',00' }}\n" \
      "{{ 1 | format_cents_as_eur_de: space: nil }}")

    expect(problems).to match([
      "Liquid error (line 1): unknown option zero_cent",
      "Liquid error (line 2): options need a name, such as zero_cents: \",00\"",
      a_string_starting_with("Liquid error (line 3): options must be texts")
    ])
  end

  it "raises with the problems instead of rendering a broken text", :aggregate_failures do
    expect { described_class.render("{% if %}") }.to raise_error(described_class::Error, /syntax error \(line 1\)/)
    expect { described_class.render("{% for i in (1..100000) %}0123456789{% endfor %}") }
      .to raise_error(described_class::Error, /limits exceeded/)
  end
end
