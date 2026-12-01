# Log entries

Besides the changes PaperTrail records, the wagon writes entries of its own
into `versions`: a tag added or removed, a note such as "informed about the
upcoming direct debit". They show in the log of their `main` (a person's or a
group's log page), whatever their `item` is.

## The columns

- `event`: the event, always starting with `wsjrdp_` (`Wsjrdp::LogEvents`).
- `wsjrdp_data` (jsonb, not null, default `{}`): the data of the event, in the
  keys the event defines below.
- `additional_info` (jsonb, not null, default `{}`): metadata of any entry,
  the same for all events, e.g. the script that wrote it.
- `item`, `main`, `whodunnit`, `whodunnit_type`, `created_at` as for any
  version. `whodunnit` is the author's id as text; a person given there is
  stored by id. Older entries of the core's login block and impersonation
  hold the author's name instead.

`wsjrdp_data` has a GIN index (`jsonb_path_ops`). It serves containment
queries, not `->>` or `?`:

```sql
SELECT * FROM versions WHERE wsjrdp_data @> '{"category": "pre_notification"}';
```

```ruby
PaperTrail::Version.where("wsjrdp_data @> ?", {category: "pre_notification"}.to_json)
```

## Writing

```ruby
Wsjrdp::LogEntry.record!(item, "wsjrdp_add_tag", {"tag_name" => name})
Wsjrdp::LogEntry.note!(person, category: "pre_notification", message: "…")
```

`main` defaults to the item, `whodunnit` to `PaperTrail.request.whodunnit`.
Nothing is checked. A script writes the same row with an `INSERT` into
`versions` (`wsjrdp_data` as JSON), in the transaction of the change it logs.

## The events

| Event | `wsjrdp_data` | Shown as |
|---|---|---|
| `wsjrdp_add_tag` | `tag_name` (text) | Tag *name* hinzugefügt |
| `wsjrdp_remove_tag` | `tag_name` (text) | Tag *name* entfernt |
| `wsjrdp_note` | `category` (text), `message` (text), any further keys | *Category label*: message; a link for `pre_notification_id` |

The tag entries also keep their old form in `object_changes`
(`{"tag" => [old, new]}`); an entry written before `wsjrdp_data` existed has
only that, and the log reads it from there.

Categories of `wsjrdp_note` with a label (`version.wsjrdp_note_categories`):

| Category | Label |
|---|---|
| `debit_return` | Rücklastschrift |
| `pre_notification` | Vorabankündigung Lastschrift |
| `primary_role_change` | Hauptgruppe/Rolle gewechselt |
| `deregistration_form` | Abmelde-Formular verschickt |
| `deregistration_confirmation` | Bestätigung der Abmeldung verschickt |

`pre_notification` is one mail of `create_and_send_pre_notifications.py`
(wsjrdp_scripts). `item` is the pre-notification, `main` the person. The entry
is written before sending and updated with the result. The pre-notification's
page lists its entries as "Versand".

| Keys | Content |
|---|---|
| `script`, `run_started_at`, `batch_name` | the run |
| `payment_initiation_id`, `pre_notification_id` | order and pre-notification |
| `pre_notification_recorded` | `false`: mail without pre-notification; `item` is the person, `pre_notification_skip_reason` the reason |
| `collection_date`, `amount`, `currency`, `dbtr_name`, `dbtr_iban`, `mandate_id`, `description`, `debit_sequence_type`, `payment_role` | the debit as announced; `amount` in euros |
| `email_status` | `prepared`, `sent`, `failed` (`email_error`) or `no_recipients`; still `prepared` after the run: aborted before the mail was sent or its result saved |
| `email_message_id`, `email_subject`, `email_date`, `email_from`, `email_to`, `email_cc`, `email_bcc`, `email_reply_to` | headers; addresses as lists |
| `email_envelope_from`, `email_envelope_to` | SMTP `MAIL FROM` and `RCPT TO` |
| `email_sent_at`, `email_smtp_refused` | if `sent`: time and refused recipients |
| `email_imap_mailbox`, `email_imap_uid` | if `sent`: the copy in the sent folder |
| `email_eml_name`, `email_eml_zip_name`, `email_eml_size`, `email_eml_sha256` | the EML file |

`deregistration_form` is written when a script reports the mail it sent the
Abmelde-Formular with (`Wsjrdp2027::DeregistrationFormSent`, see
`doc/wsjrdp/deregistration.md`): the data holds the mail (`email_sent_at`,
`email_to`, `email_cc`, `email_bcc`, `email_subject`, `email_message_id`),
`deregistration_issue`, `form_created_date`, the `note_id` of the person
note written with it and the `deregistration` JSON the mail was built from;
`whodunnit` is the API key.
`deregistration_confirmation` is the same for the confirmation
`bestätigung_abmeldung.py` sent (`Wsjrdp2027::DeregistrationConfirmationSent`),
without a person note. Both are also events of the deregistration row
(`wsjrdp_deregistration_events`, `doc/wsjrdp/deregistration.md`).

`primary_role_change` is written by the dialog Hauptgruppe/Rolle wechseln
(`Wsjrdp2027::PrimaryRoleChange#save!`): the message sums the change up as
the dialog's last step does, one entry for all of it; the data holds the
values as `[old, new]` (`primary_group_id`, `role_type`, `payment_role`,
`regular_full_fee_eur` as numbers, `status`, `unit_code`, `wsj_role`) plus
`contract_replaced`, `role_created` and the roles: the new primary role
(`new_role`, created or held already), those that end or stay (`ended_roles`,
`kept_roles`), as `{id, type, group_id}` each. A role that began the same
day is deleted when it ends, so its id alone may point to nothing.

Any other category is written and shown as it is. The message is shown on one
line (white space squeezed), escaped -- plain text, no HTML.

## `wsjrdp_data` on PaperTrail's own versions

`wsjrdp_data` is also filled on PaperTrail's ordinary `create`, `update` and
`destroy` rows of one model, through its `meta` option, without an event of
its own:

| `item_type` | `wsjrdp_data` |
|---|---|
| `WsjrdpCredential` | the sorted names of the secret fields that changed, under the keys that have any: `secret_fields_set`, `secret_fields_changed`, `secret_fields_resealed` (a re-key), `secret_fields_removed` (a field removed; on `destroy`, every secret field); `{}` when no secret field changed |

No sealed text is in any column of `versions` (see
[credentials.md](credentials.md), "The trail: PaperTrail"). A save that
changes secret fields only is no change PaperTrail sees, so the model
writes that `update` row itself, with the request's whodunnit,
`mutation_id` and `whodunnit_type` and nothing in `object` or
`object_changes`. The core shows these rows by its own rules, without
`wsjrdp_data`.

## Showing

`Wsjrdp2027::PaperTrail::VersionDecorator#changes` shows an entry by its
definition in `Wsjrdp::LogEvents::EVENTS`:

- the data is `wsjrdp_data`; where that is `{}`, what the event's `legacy`
  makes of the YAML in `object_changes`,
- the sentence `version.<event>` with the event's `params`, each value
  escaped and formatted by its type (`:text`, `:date`, `:cents`, `:person`,
  `:group`, `:list`, `:note_category`, `:pre_notification`); a missing or
  empty value is "–",
- a line "Label: value" per key of the event's `details` that the data has,
- keys the event does not define are not shown.

An event the register does not know, or whose sentence cannot be made, shows
as "Eintrag *event*" with every key and value of its data. The log page never
fails on an entry.

A new event needs a definition in `EVENTS` and its sentence in the locale; a
new note category needs nothing (a label in `version.wsjrdp_note_categories`
if it should have one).
