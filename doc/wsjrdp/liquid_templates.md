# Liquid templates

`Wsjrdp::LiquidTemplate` turns a template and its values into a text, for
example the text of a mail:

```ruby
Wsjrdp::LiquidTemplate.render("Hallo {{ name }}", name: "Anna") # => "Hallo Anna"
```

The result is plain text. Values are not escaped, so a template for HTML
must use the filter `escape`.

Templates use [Liquid](https://shopify.github.io/liquid/). It is close to
the Jinja templates of the scripts, and a template cannot run Ruby code,
so people may edit templates in the app.

```liquid
{% for name in deregistration.contract_names %}Hallo {{ name }}{% unless forloop.last %}, {% endunless %}{% endfor %},
{% assign count = deregistration.contract_names | size %}
{% if count > 1 %}ihr kommt{% else %}du kommst{% endif %} nicht mit.
Bitte bis zum {{ reply_due_date | date_de }} zurückschicken.
```

Differences from Jinja:

| Jinja | Liquid |
|---|---|
| `{% if not loop.last %}` | `{% unless forloop.last %}` |
| `{{ list \| length }}` | `{{ list \| size }}` |
| `{% set x = … %}` | `{% assign x = … %}` |
| `{% elif x %}` | `{% elsif x %}` |
| `(a or b) and c` | two nested `if`; Liquid has no parentheses |
| `{% if text %}` | `{% if text != blank %}`; an empty text and 0 are true |
| `{{ "a" if x else "b" }}` | `{% if x %}a{% else %}b{% endif %}` |
| `{{ a + b }}` | `{{ a \| plus: b }}` |
| `{{ text \| upper }}` | `{{ text \| upcase }}` |
| `{{ d \| strftime("%d.%m.") }}` | `{{ d \| date: "%d.%m." }}` |
| `{% include "x.txt" %}` | `{% render "x" %}`, see [text_blocks.md](text_blocks.md) |
| `{{ EMAIL_SIGNATURE_CMT }}` | `{% render "signature/cmt" %}` |
| `{# comment #}` | `{% comment %}comment{% endcomment %}` |
| `x in ["a", "b"]` | `x == "a" or x == "b"` |
| `f(a, b)` as a filter | `f: a, b` or `f: key: value` |

Our filters, named as in the scripts:

| Filter | Example | Result |
|---|---|---|
| `date_de` | `{{ "2027-01-04" \| date_de }}` | `04.01.2027` |
| `month_de` | `{{ 3 \| month_de }}` | `März` |
| `month_year_de` | `{{ date \| month_year_de }}` | `Januar 2027` |
| `short_month_year_de` | `{{ date \| short_month_year_de }}` | `Jan 27` |
| `format_cents_as_eur_de` | `{{ 144000 \| format_cents_as_eur_de }}` | `1.440,— €` |
| `format_eur_as_eur_de` | `{{ 12.5 \| format_eur_as_eur_de: zero_cents: ",00", space: " " }}` | `12,50 €` |
| `format_iban` | `{{ iban \| format_iban }}` | `DE02**************2051` |
| `raise_runtime_error` | `{{ "no date" \| raise_runtime_error }}` | a problem, no text |

The Liquid standard filters work too. The date filters read dates as
[`Wsjrdp::DateInput`](date_input.md) does. An empty value gives an empty
text.

An amount is a number or a text with a decimal point (`"1234.5"`). The euro
filters round half cents away from zero (the scripts round them to the even
cent) and take two options: `zero_cents` replaces `,00`, `space` stands
before the euro sign. Both may be empty for a compact text:
`{{ 144000 | format_cents_as_eur_de: zero_cents: "", space: "" }}` gives
`1.440€`. Another option is a problem.

The rules are strict. An unknown variable, an unknown filter, a value a
filter cannot read and a syntax error are problems, mostly with their line.
`render` raises them; `problems` lists them, for example for a preview.

## Limits

Limits on the length of the output and on loops stop most templates that
run away. They do not count the texts between two filters, so a chain of
`split` and `join` can still use much time and memory. Let only trusted
people edit templates.

Values are texts, numbers, dates, booleans, lists and hashes. A record such
as a `Person` raises an `ArgumentError`, because a template could read all
its attributes. Pass only the values the text needs, or a `Liquid::Drop`.
