# Personal accounts (Debitoren/Kreditoren): DATEV ↔ Moss data model

This document describes, how supplier/creditor master data flows between
**Moss** (spend management, the system where suppliers are created) and **DATEV
Rechnungswesen** (bookkeeping), and how it maps onto our tables:
`moss_suppliers` holds the Moss suppliers, `wsjrdp_personal_accounts` the
numbers with their DATEV and Hitobito values. A number row links the one
supplier that owns its number (`moss_uuid`; doc/fin/master_numbers.md).
Based on a field-by-field comparison of two real exports of the same 88
creditors:

* A Moss supplier export (27 columns, UTF-8; the columns are
  flattened/renderered views of the [Moss API `Supplier`
  object](https://developers.getmoss.com/api/get-supplier-by-id), schema:
  [`Supplier.yaml`](https://developers.getmoss.com/specs/latest/schemas/Supplier.yaml)).
* A DATEV export, format category 16 **"Debitoren/Kreditoren"** v5 (254 fields,
  CP1252/`;`, DTVF header line), field semantics per DATEV service information
  [1003221 "ASCII-Import: Feldbeschreibungen für
  Standardformate"](https://apps.datev.de/help-center/documents/1003221),
  chapter 6. Only **49 of 254** fields carry any value in our data — counting
  the empty string and `0` as empty, but `0,00` as a value (the importer instead
  treats all three as empty, which yields 38).

## Concepts

* A DATEV **Personenkonto** (personal account) is a subledger account for a
  business partner: **Debitor** (customer, receivables) or **Kreditor**
  (supplier, payables). Its number is one digit longer than the Sachkontenlänge
  ("Personen-Kontonummer: Sachkontennummernlänge + 1", doc 1003221) — with our
  5-digit chart (SKR 42) personal accounts are 6-digit: Debitoren
  `1xxxxx`–`6xxxxx`, Kreditoren `7xxxxx`–`9xxxxx`. The model takes the length
  from the setting `fin.ledger_account_number_length`.
* **Moss is the primary source for suppliers.** Suppliers are created/edited in
  Moss; an automatic sync (Moss → DATEV, via the DATEV Rechnungsdatenservice
  used by the [Moss–DATEV
  integration](https://www.datev.de/web/de/marktplatz/moss)) creates the
  matching Kreditoren-Personenkonto in DATEV. Only payables exist today: all 88
  rows are Kreditoren. That follows from the number range `7xxxxx`, not from
  `Adressattyp` — that field says *Unternehmen*, see below. Participant fees are
  NOT booked through Debitoren.


## Common fields

Several fields/columns contain identical values, i.e., are truly synced between
Moss and DATEV. Both tables use the same column names for them; the Moss
value is in `moss_suppliers`, the DATEV value in `wsjrdp_personal_accounts`:

| Moss column | DATEV field (exact) | eq/n | Column |
|---|---|---|---|
| `Supplier Number` | `Konto` | 88/88 | `code` (Moss), `number` (DATEV) |
| `Supplier Name` | `Name (Adressattyp Unternehmen)` | 86/88 ¹ | `name` |
| `IBAN` | `IBAN-Nr. 1` | 59/59 | `iban` |
| `SWIFT-Code` | `SWIFT-Code 1` | 51/51 | `bic` |
| `Street` | `Straße (Rechnungsadresse)` | 59/59 | `street` |
| `Second line` | `Adresszusatz (Rechnungsadresse)` | 0/0 ² | `address_second_line` |
| `Post code` | `Postleitzahl (Rechnungsadresse)` | 59/59 | `post_code` |
| `City` | `Ort (Rechnungsadresse)` | 57/59 ¹ | `city` |
| `Country` | `Land (Rechnungsadresse)` | 61/61 | `country` |

¹ Note: The mismatches are pure **transliteration**: the DATEV DebKred export is
CP1252 (per DATEV document
[1003221](https://apps.datev.de/help-center/documents/1003221), chapter 2.  All
format categories use `Zeichensatz: ANSI`) and cannot represent all European
scripts, in particular Polish diacritics, so the export carries `ą → a`, `Ś →
S`, `ń → n`. Moss keeps the original Unicode. Comparing such values needs care,
otherwise a DATEV import silently degrades the stored Unicode, cf.,
[datev_cp1252.md](datev_cp1252.md).

² The second address line is empty on all 88 rows on **both** sides, so there
is no row on which the two could be compared — the pairing rests on the field
semantics (Moss API `address.addressLine2`, DATEV's Rechnungsadresse block),
not on observed data. Both sources map it onto `address_second_line` of
their table.

Each source writes only its own table, cf., [Importing](#importing).


## Fields with same information but distinct encoding

In these cases we keep both encodings, but chose a leading encoding which gets a
dedicated database column.

| Moss | DATEV | Relation | Stored — Moss side | Stored — DATEV side |
|---|---|---|---|---|
| `Type` = `COMPANY` | `Adressattyp` = `2` | Same meaning. DATEV codes (doc 1003221 field 7, there spelled "Adressatentyp"): `0` = keine Angabe, `1` = natürliche Person, `2` = Unternehmen (default). All 88 rows carry `2`. Note this says *company vs. natural person*, it does not say Kreditor. Moss API enum: only supplier objects, always companies here. | `moss_suppliers.supplier_type` (enum verbatim) | `other_datev_columns["Adressattyp"]` |
| `Payment Method` = `SEPA` | `Zahlungsträger` = `7` | DATEV codes (field 136): blank/`0` = per master data, `7` = SEPA-Überweisung mit einer Rechnung, `8` = SEPA-Überweisung mit mehreren Rechnungen, `9` = keine Überweisungen, Schecks. 79 of 88 rows carry `7`; 9 rows have no Zahlungsträger despite Moss `SEPA`. | `moss_suppliers.default_payment_method` (value verbatim) | `other_datev_columns["Zahlungsträger"]` |
| *(Moss API `id`, a UUID)* | `Nummer Fremdsystem` | **The sync's foreign key**: first 15 characters of the Moss supplier UUID (field 220 is `Text 15`). Populated on 77/88 rows — the remainder were presumably created before the sync or manually in DATEV. | `moss_suppliers.moss_supplier_uuid` — from the Moss API; the CSV export does not carry the UUID. The number row's `moss_uuid` names its owner. | `datev_nummer_fremdsystem` |


## Derived / redundant DATEV fields

* `Kunden-/Lief.-Nr.` simply repeats `Konto` in the available data set (81/81
  where set).
* `Kurzbezeichnung` is `Name` truncated to 15 characters (78/88; field is `Text
  15`). It is stored as `datev_short_name`, which is a DATEV artifact that at
  the moment is distinct from the Hitobito-specific `short_name`.  Like every
  free-text column a DATEV import writes, it is compared transliteration-aware
  (see [datev_cp1252.md](datev_cp1252.md)).
* Structurally filled on all 88 rows, but with one constant value — no
  information: `Skonto in Prozent (Debitor)`, `Kreditoren-Skonto 1/2/4/5 %`,
  `Mahngebühr 1–3`, `Verzugspauschale 1–3` (all `0,00`), plus `Insolvent` and
  `Zahlungsbedingung` (both `0`, i.e. "nein" and "no payment-term key
  assigned"). Note the counting rule above: `0,00` counts towards the 49
  populated fields, `0` does not.


## Fields that exist in only one system (and are populated)

**DATEV only** (kept verbatim in `other_datev_columns` by the DebKred import
branch):

* **Bank account blocks 1–5** (`IBAN-Nr. 1..5`, `SWIFT-Code 1..5`,
  `Bankbezeichnung n`, `Bankleitzahl n`, `Länderkennzeichen n`, `Kennz.
  Hauptbankverb. n`). Moss stores exactly one IBAN/BIC, DATEV offers five slots
  — but **no supplier here actually has a second bank account**: 54 of 88 fill
  exactly one slot, 29 fill none, and the 5 filling 2–5 slots repeat **the same
  IBAN** in every slot (0 of 5 carry distinct IBANs). The extra slots are sync
  duplicates, not additional accounts. `Kennz. Hauptbankverb.  n` marks the slot
  payments use, and that is always the last filled one.  Only that slot is
  trustworthy: for the three creditors with a foreign bank (accounts 700027,
  700072, 700081) it carries the real `Länderkennzeichen` (AT, PL, IT) and the
  only `Bankbezeichnung`, while the earlier duplicate slots claim `DE` for a
  byte-identical IBAN.
* `EU-Land` / `EU-UStID` — a **USt-IdNr only**, split into country prefix and
  number (10 of 88 rows). Moss stores its counterpart concatenated in one field,
  which also accepts non-VAT tax numbers — see `Vat ID` below.
* `Adressart` = `STR` (address is a street address) and `Kennz.
  Korrespondenzadresse` = `1` — both on the same 4 rows; the other 84 rows have
  an empty `Adressart` and `Kennz. Korrespondenzadresse` = `0`.
* Present in the format but genuinely empty on all 88 rows (worth knowing):
  `SEPA-Mandatsreferenz 1..10`, the natürliche-Person name fields, `Sprache`,
  the individual fields (`Indiv. Feld 1..15`), and `Abw. Kontoinhaber 1..10`.

**Moss only** (columns of `moss_suppliers`):

| Moss column | Meaning (per [Moss API](https://developers.getmoss.com/api/get-supplier-by-id)) | Our column |
|---|---|---|
| `Status` (`ACTIVE`/`DEACTIVATED`; API enum also `DELETED`) | supplier lifecycle in Moss: 79 active, 9 deactivated | `moss_status` |
| `Vat ID` | Tax identifier of the supplier (API `vatIdNo`). **Not reliably a VAT id**: Moss accepts whatever is entered. 19 of 88 rows are populated; 10 of those are a real USt-IdNr and equal DATEV's `EU-Land` + `EU-UStID` concatenated (10/10 verified). The other 9 have no DATEV counterpart at all (`EU-UStID` empty, because that field only ever holds a USt-IdNr): 5 are a German *Steuernummer* in slash notation (`12/345/67890` and variants), the remaining 4 are bare digit strings of 9–11 digits with no separator. So treat the DATEV correspondence as conditional, and do not parse the first two characters as a country code without checking. | `vat_id` |
| `Expense account` / `Expense account code` | default expense sub-category (API `defaultExpenseAccountId`) | `default_expense_account_uuid` (API) |
| `Cost Center Name`/`Cost Center Number` | default cost center (API `defaultCostCenterId`) | `default_cost_center_uuid` (API) |
| `Cost Carrier Name`/`Cost Carrier Number` | default cost carrier = our tax sphere (API `defaultCostCarrierId`) | `default_cost_carrier_uuid` (API) |
| `Team Name` | default team (API `defaultTeamId`) — Moss concept, absent in DATEV | `default_team_uuid` (API) |
| `VAT Code`/`VAT Rate`/`VAT Name` | default VAT rate (API `defaultVatRateId`, resolved) | `default_vat_rate_uuid` (API, `moss_tax_rates`) |
| `Payment term - Number`/`- Description` | default payment terms (API `paymentTermId`, resolved) | `default_payment_term_uuid` (API, `moss_payment_terms`) |
| `Account Holder Name` | bank account holder if it differs from the supplier name. DATEV has per-bank equivalents (`Abw. Kontoinhaber 1..10`), unpopulated here, so there is nothing to reconcile. | `account_holder_name` (CSV) |
| `Currency` | Supplier default currency (API `currency`, ISO 4217): EUR on 78, PLN on 2, empty on 8 of 88. Worth keeping: the two PLN suppliers are **exactly** the creditors of our four foreign-currency bookings, so the field predicts where `transaction_currency ≠ base_currency` occurs. DATEV has no counterpart — its DebKred field `Währungssteuerung` is unused in our data. | `currency` |

The second address line is not listed here: both systems have the field (Moss
`Second line`, DATEV `Adresszusatz (Rechnungsadresse)`), both sources map it
onto `address_second_line`, and both are empty on all 88 rows — see the
[Common fields](#common-fields) table, footnote ².


## Importing

Each source writes its own table:

* **Moss → `moss_suppliers`**: the Synchronisation ([sync.md](sync.md)),
  from the API and from the supplier CSV export. It keeps the Unicode Moss
  stores. On a number row it writes only `moss_uuid`, `status`, the name by
  the name rule of the sync and, on a new row, `account_kind`; never bank
  details or address.
* **DATEV → `wsjrdp_personal_accounts`**: the DebKred import of
  wsjrdp_scripts. It derives `account_kind` (`CREDITOR`/`DEBITOR`) from the
  number range and never touches the Hitobito-owned `short_name`, `aliases`,
  `description`, `comment`, `status`, `represented_person_id` and
  `additional_info` (`display_short_name` — short_name falling back to name —
  is generated by the database and cannot be written at all). Fields without
  a column stay verbatim in `other_datev_columns`, keyed by their header.
  * An empty bank or address field clears the stored value; only an empty
    `name` keeps the stored one.
  * `name` is compared transliteration-aware: a DATEV name equal to the
    stored one in CP1252 does not overwrite it
    ([datev_cp1252.md](datev_cp1252.md)).
  * `iban` and `bic` come from the bank slot marked `Kennz. Hauptbankverb.`;
    without such a slot they stay empty. Every slot stays in
    `other_datev_columns`.
  * `datev_seen_at` is the creation time of the newest DATEV file that
    contained the number.

The DATEV bank details and address of a personal account are stored only:
no page shows them and no reader uses them.


## Consequences for our model

* The bank details of a Kreditor are those of its owner supplier
  (`WsjrdpPersonalAccount#bank_details`: account holder, IBAN, BIC,
  address), when the supplier exists and is neither removed from Moss nor
  DELETED — a usable supplier. Without one there are none.
* Unmapped extra fields land in `other_moss_columns` / `other_datev_columns`
  keyed by the original header, so nothing an export ships is silently dropped.
* The DATEV bank slots 2–5 need no model of their own: in the current data they
  only ever duplicate the main slot. Should a supplier ever gain a genuinely
  second account, that assumption has to be rechecked — the marker to watch is
  `Kennz. Hauptbankverb. n` pointing at a slot with a different IBAN.
* All 88 personal accounts are Kreditoren today. Debitoren (`1xxxxx`–`6xxxxx`,
  `account_kind = 'DEBITOR'`) are prepared for in the schema (`account_type`
  routing in `datev_bookings`) but unused.


## The person a personal account stands for

`represented_person_id` names the person a personal account stands for,
typically the Kreditor "TN <person id>" a refund is paid to. No import writes
it. The tab Abstimmung › Kreditoren ↔ Personen
(`Fin::PersonalAccountPeopleController`) sets and clears it:

* Suggestions are the accounts named exactly `TN <id>` that stand for no
  person yet, each with the person `<id>`. Where the account's IBAN is the
  person's mandate IBAN or the refund IBAN of their deregistration, the
  column IBAN-Abgleich says so. A suggestion is preselected only where the
  IBAN matches and all bank details equal the refund account's (holder,
  IBAN, BIC, address; `Wsjrdp2027::PersonalAccountBankDeviations`), and
  never for an account without a usable supplier.
* Linking never overwrites a link. `represented_person_link_meta` keeps who
  linked it, when, and whether the IBAN matched (`name_iban` or `name`;
  doc/fin/recon_linking.md).
* A rejected person is kept in
  `additional_info["denylist_represented_person_candidates"]` and not suggested
  again until it is restored.
* A second table lists every linked account; unlinking clears both columns.
* A personal account's bank details are compared with the account the
  refund goes to: the one stored on the person's current deregistration,
  else the person's bank account
  (`Wsjrdp2027::PersonalAccountBankDeviations.for_refund`). That comparison
  marks the rows and decides the suggestions' preselection. A separate table
  above the suggestions lists the linked accounts whose bank details differ.
  The fee page warns by the same rule. The deregistration tab compares the
  same bank details, plus the default ledger account, cost center, sphere
  and team. A field the refund account leaves empty is not compared. All of
  them skip an account without a usable supplier, but not one with a
  deactivated supplier. Such an account has no values to compare or take
  over.
* A row's detail shows the bank details of the personal account, the person
  and the current deregistration side by side. Grey, dotted text marks where the
  person differs from the deregistration. That is no error: the refund may go
  to another account than the mandate. The person's and the deregistration's
  values and the forms below show only to who may see the person's
  finances (`:show_finance`).
* One value per field is chosen there (`Wsjrdp2027::BankDetailSources`),
  only where the sources differ, the address as a whole, nothing at first.
  Each target has a button: the person's bank account and the
  deregistration's bank details. It opens a form below the table with the
  chosen values where they differ. The form saves nothing by itself. On the
  person's form, a new IBAN or account holder needs a new SEPA mandate; the
  form says so.
* The deregistration's bank details lock once its form or receipt is made,
  the form is sent or the deregistration is final. The reason shows below the
  buttons. Discarding the form, or a
  receipt without a form, clears them, and the person's bank account applies
  again. A new version of the deregistration starts without them too. The
  page cannot change the personal account in Moss.
* A Kreditor's edit page sets or clears the person by hand, with the same
  provenance.

Seeing the tab needs `:show` on `WsjrdpPersonalAccount`, changing anything
`:update`.

On a person's Beitrag page, Kontoverbindung shows the Kreditoren that stand
for the person to whoever has `:show` on `WsjrdpPersonalAccount`. Where there
is none, `:create` on it and `:update_finance` on the person offer
„in Moss anlegen“; the Abmeldung page offers the same in its section
„Kreditor für Rückzahlung“, and shows the linked Kreditor there instead, each
value marked where it differs from what a refund creditor should be.

The link opens a form, prefilled for its page: the Beitrag page takes the
person's current bank account and cost center 8000, the Abmeldung page the
refund account and cost center 8010; its head says so for the case at hand.
Bank account, address, ledger account, cost center (the two refund ones
first) and team can be changed, each from what Moss offers (active, with a
Moss id); the sphere is fixed. Moss takes no account holder, so the form
names the one to enter in Moss afterwards.

„In Moss anlegen“ asks once more, then sends `POST v1/suppliers` with a
write token (`Wsjrdp2027::MossSupplierDraft` builds it,
`Wsjrdp2027::MossSupplierCreation` sends it). The button stays disabled,
with the reason beside it, while no `moss_api` account has scope `write`
or an earlier attempt for the person is open. What stops the call (a
missing IBAN, a value Moss does not offer, …) shows above the form and at
its field, and nothing is sent; so do Moss's errors when Moss refuses,
each at the field its pointer names. An uncertain address only warns.

* Moss answers with the new supplier's id. Its creditor number comes a moment
  later: first Moss shows the name as a provisional code ("TN17"), then the
  accounting link sets the number. `Wsjrdp2027::MossSupplierCompletion` reads
  the supplier until it has its number, then stores it in `moss_suppliers`,
  links its number the way the supplier sync does (under the lock of the
  supplier sync), links the account to the person, and from the Abmeldung
  page as the refund account of the current deregistration.
* It reads first from the page, after pauses of 1, 2, 3, 5 and then 8
  seconds, with a spinner, for about a minute (Moss took 31 s once); then
  `MossSupplierCompletionJob` goes on in the background after 30 s, 1, 2,
  4, 8, 16 and 32 minutes. Each run is one read; the next run waits in
  `delayed_jobs` and so survives a restart. „Kreditor aus Moss übernehmen“
  on either page reads once more at once, and the supplier sync links a
  supplier of an open attempt by its Moss id once it has committed it.
  Einstellungen › Hintergrund-Jobs lists the queued runs and the logged ones.
* Setting the number by hand in Moss deletes the supplier and creates a copy
  under a new id. So an attempt without an account of the Moss id can also
  end with an active account that already stands for the person. Such a
  link is set by hand. The fee and deregistration pages check for it when
  the viewer may create the person's personal account.
  Otherwise it takes the account of the one ACTIVE supplier of the name
  sent that Moss created after the attempt started, if that account is
  active and stands for no one else. Where several have the name, it takes
  the one with the IBAN sent. Where several still
  fit, the attempt waits and both pages show a hint. For a created attempt,
  `found_by` in the file says how the account was found.
* Each attempt is a JSON file under `private/moss/writes/`
  (`Wsjrdp2027::MossWriteRecord`): what was sent, every request and answer
  (secrets cut out, personal data kept) and how it ended. A pending,
  successful or unclear attempt stops further ones for the person until
  someone has looked; a refused one does not, nor one that broke off in
  Hitobito before the call.

## Page URLs

A Kreditor's page has two URLs, both answered directly by the same
controller:

- `/fin/bookkeeping/personal_accounts/:number` for a number of letters and
  digits only. This also works for a number without master data.
- `/fin/bookkeeping/personal_accounts/by_id/:id` for any other number (a
  special number, doc/fin/master_numbers.md).

Links are built with `personal_account_page_path` (and
`edit_personal_account_page_path`), which picks the number form when it can.
An unsaved account whose number does not fit has no page URL.

## Status in the list

The Kreditoren list shows active Kreditoren by default; the status filter
shows the others (doc/fin/master_numbers.md). Its own page stays reachable
whatever the status.

## Aliases

A Sachkonto and a Kreditor may carry aliases, entered one by one on the edit
page. An alias that is also the name, short name or alias of another
Sachkonto or Kreditor -- or this account's own name -- is warned about while
typed and on the reading page; it is not refused. Case and repeated spaces do
not count.
