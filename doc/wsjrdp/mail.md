# Sending mails

`Wsjrdp::MailMessage` builds a mail, `Wsjrdp::MailDelivery` sends it.

They are separate from the mails of the hitobito core. They change no setting of
ActionMailer or Mail and register no observer, so the core sends as before.

## Building a mail

`Wsjrdp::MailMessage` is a finished mail with all that is needed to send it. The
text can come from a [Liquid template](liquid_templates.md).

```ruby
pdf = Wsjrdp::MailMessage::Attachment.new(filename: "Bestätigung.pdf", content: bytes, mime_type: "application/pdf")

message = Wsjrdp::MailMessage.build(from: "finanzen@worldscoutjamboree.de", to: ["anna@example.org"],
  subject: "Hallo", body: text, attachments: [pdf], mail_from: "anmeldung@worldscoutjamboree.de")
```

| Method | Value |
|---|---|
| `eml` | the mail as the server gets it, without a Bcc line |
| `eml_with_bcc` | the mail as it goes into the Sent folder |
| `envelope` | `mail_from` and `rcpt_to`, with the Bcc |
| `message_id` | from the header |
| `to_json` | `eml_with_bcc` and `envelope`, to store the mail |

The server delivers by the envelope, not by the headers. `mail_from` and
`rcpt_to` of `build` set it. Without them, the addresses come from the headers.
`envelope.to_json` gives the `Envelope` object of JMAP (RFC 8621, section 7):

```json
{
  "mailFrom": {"email": "anmeldung@worldscoutjamboree.de", "parameters": null},
  "rcptTo": [{"email": "anna@example.org", "parameters": null}]
}
```

`build` also sets what the gem `mail` does not set well by itself: a
`Message-ID` with the domain of `From`, the text as a part of its own when there
are attachments, and names of attachments with umlauts by RFC 2231. There is no
HTML part. `Wsjrdp::MailMessage.of(mail)` takes any `Mail::Message`.

### Storing a mail and sending it later

```ruby
stored = message.as_json                                  # for a jsonb column
message = Wsjrdp::MailMessage.from_json(stored)
```

The mail stays the same, byte for byte, with its `Message-ID` and its `Date`. So
the Sent folder never gets it twice.

The stored mail holds personal data and its attachments. Nothing stores it yet.

## Sending a mail

`Wsjrdp::MailDelivery` sends a `Wsjrdp::MailMessage`. It gets the
connections from outside: an SMTP client and, if a copy is wanted, an IMAP
client.

```ruby
account = Wsjrdp::MailAccount.fetch("anmeldung")
mailbox = Wsjrdp::MailAccount.fetch("finanzen")

message = Wsjrdp::MailMessage.build(from: mailbox.mail_from, mail_from: account.mail_from, to: to, subject: subject, body: text)

Wsjrdp::MailDelivery.session(smtp_client: account.smtp_client, imap_client: mailbox.imap_client) do |delivery|
  result = delivery.deliver(message)
end
```

1. `MailAccount.fetch` reads the credential `mail_account/anmeldung`. The object
   holds only the settings and makes the two clients below. It opens no
   connection.
2. `account.smtp_client` and `mailbox.imap_client` make the clients. Each of them
   holds its own connection, which is still closed.
3. `session` opens both connections, IMAP first. If one fails, it raises
   `Wsjrdp::MailConnectionError` and does not run the block: no mail goes out.
4. `deliver` sends one mail. Before that, it checks the IMAP connection again.
5. At the end of the block, `session` closes both, also after an error.

`deliver` also takes a `Mail::Message`. Its `smtp_envelope_from` and
`smtp_envelope_to` set the envelope, else the headers. `result.message` is
always a `Wsjrdp::MailMessage`, for example to store it.

Without `imap_client`, no copy is stored. The three senders of a mail are
independent:

| Setting | Usual value |
|---|---|
| `From` header, in the message | the mailbox of a team, for example finanzen@ |
| `mail_from` of the message, for `MAIL FROM` | the account that sends, anmeldung@ |
| `imap_client`, for the copy | the mailbox of `From` |

## The clients

| Object | From | Without it |
|---|---|---|
| `Wsjrdp::MailAccount.fetch("<account>")` | the credential `mail_account/<account>` ([credentials](credentials.md)) | raises `Wsjrdp::MailAccount::Error` |
| `Wsjrdp::BuiltinMailAccount.new` | the app's own mail setup, without a mailbox | |

Both have `smtp_client` and `mail_from`, a `MailAccount` also `imap_client`. It
raises an error when the account has no IMAP host. An SMTP client is any object
with `deliver(eml, from:, to:)` that returns a `Wsjrdp::MailAnswer`, `open`
and `close`.

With `smtp_security` `starttls` or `tls`, the password never goes over an
unencrypted connection. `none` sends without encryption.

`account.smtp_client(transcript: Wsjrdp::SmtpTranscript.new)` also collects the SMTP
dialogue, with the sign-in data masked.

## The result

`deliver` returns a result for each mail. It raises no error for a problem of
the server or the connection.

| Field | Value |
|---|---|
| `status` | `:sent`, `:failed`, or `:unknown` when the connection broke after the text: the mail may be out |
| `message` | the mail; `message_id`, `eml`, `eml_with_bcc` and `envelope` come from it |
| `sent_at` | the time, nil unless `:sent` |
| `accepted` | the addresses the server took the mail for |
| `refused` | for each other address its `address`, the `reply` of the server, and `temporary?` for a reply 4xx |
| `complete?` | sent, and no address refused |
| `server_reply` | the answer to the mail, often with the queue ID of the server |
| `error` | `kind` and `message`, else nil |
| `sent_copy` | `:stored`, `:none`, or `:failed` with the reason in `sent_copy_error` |

| `error.kind` | Meaning |
|---|---|
| `:connection` | no connection to the SMTP server or no sign-in |
| `:imap_connection` | no connection to the mailbox for the copy, so the mail was not tried |
| `:refused` | the server refused every recipient |
| `:rejected` | the server refused the sender or the mail |
| `:unknown` | see `status`; do not send again without a check |
| `:no_recipient`, `:switched_off` | not tried: no address, or `perform_deliveries` is off |

`accepted` does not mean delivered. The server usually knows only the mailboxes
of its own domains. When another server refuses the mail later, a bounce mail
goes to the address in `MAIL FROM`. The app does not read bounces.

A test server that refuses all but one domain:
`mailpit --smtp-allowed-recipients '@example\.org$'`.

## Many mails

The connections stay open until the end of the session. So send many mails in
one session. When a server closed a connection between two mails, a new one
opens. No mail is sent twice.

A message can go to some of its addresses only, for example to those the server
refused for now:

```ruby
later = result.refused.select(&:temporary?).map(&:address)
message.with(envelope: message.envelope.with(rcpt_to: later))
```

Use one session for each thread. Stop a series after an error of the kind
`:connection` or `:imap_connection`: each further mail would try to sign in again.

## The copy in the Sent folder

`Wsjrdp::ImapClient` stores the copy by IMAP, always with TLS from the
start (port 993). It reads these fields of the credential:

| Field | When it is empty |
|---|---|
| `imap_host` | the account has no IMAP client |
| `imap_port` | 993 |
| `imap_username`, `imap_password` | the SMTP field is used |
| `sent_folder` | the folder the server marks as Sent, else `Sent` |

Write `sent_folder` as plain text, with umlauts and with the server's
separator (`INBOX/Gesendet`). The folder must exist.

The copy has the Bcc line, so that the team sees who got the mail.

The copy can still fail after the sending, for example when the mailbox is full.
The mail counts as sent then. `store_sent(result.eml_with_bcc)` of the IMAP
client tries again. It never stores a mail twice, because it looks for the
Message-ID first.

To test a new account without sending or storing anything, run this in
the console. It signs in, opens the folder read-only and returns its name:

```ruby
Wsjrdp::MailAccount.fetch("<account>").imap_client.check
```
