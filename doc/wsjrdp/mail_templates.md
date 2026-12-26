# Mail templates

A mail template describes a mail to one person: who gets it, who sends it and
what it says. The templates are in the table `wsjrdp_mail_templates`
(`WsjrdpMailTemplate`).

**State:** only the table and its model exist. No page edits a template, and
nothing sends one.

## Content

`namespace` and `key` name a template, for example `mails/deregistration_form`.
The default namespace is `mails`.

`subject` and the body are [Liquid templates](liquid_templates.md). `body_kind`
says which columns make the body:

| `body_kind` | HTML part | Text part | In the scripts |
|---|---|---|---|
| `text` | – | `text_body` | `content` |
| `html` | `html_body` | – | not possible |
| `html_auto_text` | `html_body` | made from the HTML | `html_content` |
| `html_text` | `html_body` | `text_body` | `content` and `html_content` |

The model refuses all kinds but `text` until they can be sent. The two kinds
with both parts become `multipart/alternative`. Attachments go around it as
`multipart/mixed`.

`signature_kind` names the signature. It is a [text block](text_blocks.md) in
the namespace `signature` and follows the body after an empty line, as in the
scripts. For HTML it needs a block of its own.

| `signature_kind` | Signature |
|---|---|
| empty | none |
| `:sending_person` | `signature/person:<id>` of the person who sends. During an impersonation this is the real user |
| `signature/cmt` | this block |
| `signature/person:65` | the signature of person 65, whoever sends |

## Recipients and sender

| Column | When it is empty | In the scripts |
|---|---|---|
| `recipient_rule` | – | `query.use_sepa_mailing`, `include_sepa_mail_in_mailing_to` |
| `extra_to`, `extra_cc`, `extra_bcc` | nothing is added | `extra_email_to`, … |
| `reply_to` | the rule | `email_reply_to` |
| `from` | the rule | `email_from` |
| `mail_from` | anmeldung@ | `from_addr` |
| `sent_mailbox` | the mailbox of `From`; `none` stores no copy | the account of the config |

`mail_from` and `sent_mailbox` are addresses of a `mail_account`
[credential](credentials.md).

## Not part of a template

These settings of a mailing in the scripts belong to one sending, not to
the text. They need a table of their own:

- the people (`query`, `email_only_where`, `limit`)
- the changes to people (`updates`) and the log entry (`log_note`)
- the values for this sending (`jinja_extra_globals`, `collection_date`)
- the state of each mail: prepared, sent, failed or no recipient, with its EML,
  envelope, Message-ID and SMTP answer

A sending should render all mails before the first one goes out. It should also
keep the rendered mails, so that a later change of the template does not change
them.

## Open

- Attachments: the app has the PDF of the form. Only the scripts make the PDF of
  the confirmation. `attachments` already names both.
- After sending, the deregistration needs its log entry and its next status, as
  `form_sent.json` and `confirmation_sent.json` do for the scripts.
- HTML: escape the values, a preview, and the text made from the HTML.
