# Text blocks

A text block is a text that Liquid templates share, for example a signature.
The blocks are in the table `wsjrdp_text_blocks` (`WsjrdpTextBlock`).

```liquid
{% render "signature/cmt" %}
{% render "letters/closing" %}
```

The name is the `key`, or `namespace/key` for another namespace than `texts`.
It must be a text in quotes, not a variable. Each name exists only once.
Namespace and key have lower case letters, digits and `_`, never a `/`.

| Column | Meaning |
|---|---|
| `format` | `plain`: used as it is, also with `{{` in it. `liquid`: rendered |
| `category` | groups the list, for example `signature` |
| `person_id` | the person the block belongs to; only information |

The namespace `signature` holds the signatures a [mail
template](mail_templates.md) can choose by `signature_kind`.

The signature of a person is `signature/person:<id>`. Its `person_id` comes from
the key. When the person is deleted, the block stays without a person.

## Values in a block

| Value | In the block |
|---|---|
| given to the template, as `person` and `today` | known |
| set by `assign` in the template | unknown; pass it |
| set by `assign` in the block | known only there |

```liquid
{% render "greeting", word: "Moin" %}
{% assign word = "Hallo" %}{% render "greeting", word: word %}
{% render "installment" for person.installments as item %}
{% render "installment" with person.installments[0] as item %}
```

A passed value is known only in this block, not in the blocks it renders. Name
the values a block needs in its description.

## Checks

The rules in a block are as strict as in the template: an unknown variable or
filter is a problem with the name of the block and the line. Liquid checks only
what it runs. A mistake in a branch of an `if` shows only for a person the
branch is for. Render all mails before you send the first one.

A block is not saved when its Liquid syntax is wrong. A block that another block
or a [mail template](mail_templates.md) renders cannot be deleted or renamed.
The same applies to the signature of a mail template.

A template can name a block that does not exist yet. `missing_names` lists these
blocks. Rendering gives a problem as soon as it needs such a block, and also for
blocks that render each other in a circle.
