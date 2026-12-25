# Synchronisation

`/fin/sync` copies data from Moss into Hitobito, part by part. A run
fetches, shows what would change, and writes only once confirmed. The
write tier and up see it (`:import_finance`, doc/roles.md), and so does a
service token with `finance:write` whose acting person is on that tier.

Tabs: Übersicht (the newest runs of every source, deleting old files),
Moss API (choose, fetch, its runs), Moss CSV (upload exports, its runs).
A run has its page at `/fin/sync/runs/:id`, whatever its source. The runs are an
expandable table: ID, start, source (what was synchronised), parts,
status, duration, rows written (who started it and the four row counts to
choose). A row opens the run's core data (`fin/sync_runs/_fields`, the
detail kit of `doc/fin/detail_partials.md`, also on the run's page) and its
parts.

## Parts

`Wsjrdp::Sync.parts`, in the order a run handles them. The tree on the page
comes from their keys, one level per segment (Moss API >
Organisationsstruktur or Stammdaten > the parts), so a whole branch is
chosen at once; `source` says what a part reads (`moss_api`, `moss_csv`):

| Key | Moss | Table |
| --- | --- | --- |
| `moss_api.organisation_structure.departments` | `/v1/departments` | `moss_departments` |
| `moss_api.organisation_structure.teams` | `/v1/teams` | `moss_teams` |
| `moss_api.organisation_structure.users` | `/v1/users` | `moss_users` |
| `moss_api.master_data.dimensions` | `/v1/dimensions` | `moss_dimensions` |
| `moss_api.master_data.cost_centers` | items of dimension `…0001` | `moss_dimension_items`, links `wsjrdp_cost_centers` |
| `moss_api.master_data.spheres` | items of dimension `…0002` | `moss_dimension_items`, links `wsjrdp_spheres` |
| `moss_api.master_data.dimension_items` | items of every other active dimension | `moss_dimension_items` |
| `moss_api.master_data.ledger_accounts` | `/v1/expense-accounts` | `moss_expense_accounts`, links `wsjrdp_ledger_accounts` |
| `moss_api.master_data.payment_terms` | `/v1/payment-terms` | `moss_payment_terms` |
| `moss_api.master_data.tax_rates` | `/v1/tax-rates` | `moss_tax_rates` |
| `moss_api.master_data.suppliers` | `/v1/suppliers` | `moss_suppliers`, links `wsjrdp_personal_accounts` |
| `moss_api.master_data.bank_accounts` | `/v1/bank-accounts` and each `/balance` | `wsjrdp_fin_accounts` |
| `moss_csv.users` | the user list export (`users.csv`) | `moss_users` |
| `moss_csv.cost_centers` | the cost center export | `moss_dimension_items` |
| `moss_csv.cost_carriers` | the cost carrier export | `moss_dimension_items` |
| `moss_csv.expense_accounts` | the expense account export | `moss_expense_accounts` |
| `moss_csv.suppliers` | the supplier list export (`suppliers.csv`) | `moss_suppliers` |

- A key never changes: the history and the file names rely on it.
- Labels: `fin.sync.parts.<key>._label`.
- `depends_on` comes along automatically (Benutzer → Teams → Abteilungen).

A part (`Wsjrdp::Sync::Part`) has three steps:

- `fetch(client)` returns `{name => JSON}`; each entry becomes a data file.
- `plan(data)` returns a `Wsjrdp::Sync::Plan`: the changes (create, update
  with old and new value, restore, remove) and the notices. Each change names
  what it writes: `target`, the model (`MossUser`, `Person`), and
  `target_column` when its values are keys inside a jsonb column
  (`additional_info`); `ref` ties it to the change of another record of the
  part (a person's fields to their Moss user). The notices come in three levels:
  a **warning** (yellow) needs a second confirmation, an **important** hint
  (blue) and a **hint** (grey) do not. What concerns a deactivated Moss
  user is a hint. A notice keeps its records (`items`, key => facts) and
  the `values` its text needs; the text itself comes from the locale when
  a page shows it. The facts are enough to show a record whose row is gone:
  values from Moss carry the prefix `moss_` (`moss_name`, `moss_email`,
  `moss_status`, `moss_code`), a person always `person_id`, `person_name`
  and `wsjrdp_role`. The page shows the records as a table, linked where the
  row is still there. Plans stored before this keep a text per record and
  their message, and show as a list. It writes nothing.
- `apply(data, plan)` writes the plan and returns the rows written
  (`Wsjrdp::Sync::Stats`: inserted, updated, deleted, soft_deleted -- the
  last for rows marked as gone; marking rows seen does not count).
- `applied` runs once the part's transaction is committed, for what must
  not be undone by a rollback (a file written, say); nothing by default.

A part that refers to another (a user to its team) checks against what the
run fetched of it, else against the table; so writing an earlier part
never changes the plan of a later one.

### The Moss lists

`Wsjrdp::Sync::MossApi::ListPart` copies one list into one table;
`Wsjrdp::Sync::MossTable` compares and writes:

- A row Moss no longer returns is marked (`moss_removed_at`), never
  deleted, and restored when it comes back. Every row returned gets
  `last_seen_at`.
- Writing takes a few statements however many rows: one insert, one upsert,
  one update.
- Removing every row, or more than five rows and more than a tenth, is a
  warning.
- The lists come 1000 to a page (the most Moss allows); the dimensions
  come in one answer without paging.
- Moss pages by offset, so a pass may repeat a record and skip another.
  When records are missing against `totalItems`, the part reads again in
  the other order. A list still short is a
  warning, and then nothing is marked removed and no row is made for a
  department Moss does not list.
- Teams, users, the four master-data lists and the items of the other
  dimensions are read as the whole list,
  and each other status as its own list: archived teams; invited,
  deactivated, hidden and staged users; deactivated and deleted master
  records. This covers a status that Moss leaves out of the whole list.
  Moss counts every status in the whole list's total, also those it
  leaves out of the list.
- Moss sends no status for a department and does not list a deleted
  one. A department Moss stops listing is marked removed and gets
  `moss_status` `DELETED`. A department a team names but Moss never listed
  gets such a row too, without a name, so the team always shows its
  department. The teams are those of this run; without the teams part,
  the teams in Moss from the table. When Moss lists the department again,
  the row is restored and `moss_status` is empty.

Hitobito's own: the `comment` of each row, the person of a Moss user and
its mark `person_not_needed`. The sync fills an empty person with the one
person whose `moss_email` is the user's (ignoring case), and never
replaces one. A user without a person is noted unless it is marked
`person_not_needed` or is Moss's stand-in for a deleted user (first name
`deleted.user`, or an e-mail without `@` that starts with it). An
applied run of the API users part sets the mark for such stand-ins; a
preview does not write it. The sync never clears the mark.

A person whose `moss_email` is no user's is an important hint, but only
a hint when no user is to be expected: without a contract
(`contract_status` none), or deregistered with the contract ended. Each
names the person's status, contract and role (`wsjrdp_role`), and whether
a user of the same first and last name exists. A person marked
`moss_user_not_needed` gets neither.

A user whose person has no contract (`contract_status` none) is an
important hint, unless the person is marked
`moss_access_without_contract`. The mark counts only while there is no
contract. A user not `DEACTIVATED` whose person's contract ended is a
warning: the Moss access must be deactivated. No mark suppresses it, and
`replacement_pending` counts as a running contract. Both person marks
are set in the person form, beside the Moss e-mail, by users with the
`update_moss_email` permission.

That person also gets `moss_status`, `moss_team` (the team's name) and
`moss_roles` in `additional_info`, as the CSV import of wsjrdp_scripts
writes them; an empty value removes the key, roles are sorted. One
statement writes every person, with one PaperTrail version each. The phone
comes from the CSV export only.

### The master data

The cost centers, cost carriers, expense accounts and suppliers are Moss
lists like the others (`Wsjrdp::Sync::MossApi::MasterPart`): each record
gets a row in its Moss table, keyed by its UUID, with its code and
`moss_status` as Moss sends them. A dimension part compares, removes and
counts only the items of its dimension. A supplier keeps its references as
UUIDs (`default_*_uuid`); pages find the number through the referenced
record. Account holder, type, a cost center's manager and an expense
account's category come from the CSV exports only.

The items of all other dimensions come in one part (`DimensionItems`),
which reads the dimensions first. They own no numbers. The items of a
dimension that is not ACTIVE are not read, so they are marked removed.

After the Moss rows, a master part links the numbers of its number table (see
Owner of a number), in the same transaction. A link change is keyed
`number:<number>` and targets the number model. It writes only
`moss_uuid`, `status`, `name` and, on a new personal account,
`account_kind` `CREDITOR`; never IBAN, BIC or address.

Notices, only about records Moss lists as ACTIVE or DEACTIVATED, in every
run:

| Notice | Level |
|---|---|
| `incomplete`, `many_removed` | as for every list |
| `several_candidates` | important |
| `code_is_no_number` | hint |
| `name_changed`, for a record that owns a number | important |
| `booked_kept_active`, also for a DELETED owner | hint |

An owner change shows in the list of changes.

**Lock.** Writing a part takes the advisory lock of its key. The CSV part
of the same table and the supplier completion take the lock of the API
part too. A part that waits more than 15 seconds for a lock stops the run
with a message; it stays as it was, and „Weiter schreiben“ tries again. So only one writer at a time sets `moss_uuid` of a table; the
partial unique index on `moss_uuid` is the backstop.

### Owner of a number

`Wsjrdp::Sync::NumberLinks` is one pure function. It takes the Moss records
(UUID, code, Moss status, removed, status before) and the number rows
(number, `moss_uuid`, status, name), and gives the link changes. The API
part feeds it the Moss table as it is once the part is written, so a
record missing from a short list keeps its number. The supplier completion
feeds it the suppliers of one code.

A code gives a number only by the rule of its table; any other code links
to nothing, and `code_is_no_number` names the rule and the reason per
record. Codes are compared with case.

| Table | Code gives number N when |
|---|---|
| cost centers, cost carriers | the trimmed code is a regular number |
| ledger accounts | the code, padded with zeros to the Sachkontenlänge, is no personal-account number |
| personal accounts | the code is a creditor number |

Election per number:

1. Candidates are the records whose code gives the number. A DELETED or
   removed record is a candidate only when it is the current owner.
2. Tiers: ACTIVE, then DEACTIVATED, then DELETED (removed counts as
   DELETED). Only the best tier with a candidate counts.
3. One candidate in that tier wins, also against a current owner of a
   lower tier.
4. Several: the current owner wins when it is one of them. Else the number
   keeps its owner, or stays without one, and the part gives
   `several_candidates`.
5. No candidate: `moss_uuid` becomes NULL.

A record owns at most one number.

An ACTIVE record whose number has no row creates the row: number, Moss
name, `status` `active`, `moss_uuid`. Other columns keep their defaults (a
ledger account's `account_kind` is UNKNOWN until DATEV sets it). A
DEACTIVATED or DELETED record without a row stays unlinked.

**Status.** Before is the Moss status of the current owner before the
write; after is that of the owner after the link, a removed owner counting
as DELETED. When after is ACTIVE, DEACTIVATED or DELETED and differs from
before, `status` becomes after in lower case; else it stays. So a number
that loses its owner keeps its status, and an owner replaced by a new
ACTIVE record in the same run changes nothing.

A booked number that is `active` stays `active` when after is DEACTIVATED
or DELETED; the notice `booked_kept_active` names it. Booked means: a
ledger or personal account in `account_number` or
`offsetting_account_number`, a cost
center in `cost_center_number` or `secondary_cost_center_number`, a sphere
in `sphere_number` of `datev_bookings`.

**Name.** The Moss name is written when the row's name is blank, or equal
to the Moss name in CP1252 but different in Unicode (`Wsjrdp::Cp1252`).

### The bank accounts

The Moss wallets fill the `moss_*` columns of the finance accounts:
funding type, status, currency, and the balance and available balance.
`moss_balance_first_seen_at` is the start of the run that first read
these amounts. A closed wallet's balance is not read; its account keeps
the last one.

- A wallet finds its account by `moss_bank_account_uuid`. A wallet without
  one takes the one Moss wallet account (`transaction_type`
  `MossBalanceMovement`) without a UUID, if its currency fits.
- Any other case -- several such wallets or accounts, none, another
  currency, a UUID on a deleted account, a balance in another currency --
  fails this part (`Wsjrdp::Sync::PartError`); it writes nothing, the other
  parts go on. The sync never creates an account.
- An account Moss no longer returns gets `moss_removed_at`; when that is
  every account in Moss, it is a warning. Deleted accounts are left alone.
- The account's own `status` stays; a Moss status that differs is an
  important hint.
- The balance is kept, not compared with the transactions.

### The Moss CSV exports

A run of the source `moss_csv` starts from uploaded files
(`Wsjrdp::Sync::MossCsv::Upload`). Each file is read by `Wsjrdp::MossCsv`
(doc/fin/moss_csv.md); every known kind starts its part
(`Wsjrdp::Sync::MossCsv::FilePart`, `csv_kind`). Before a run exists, the
upload is refused when no file is known (`nothing_known`), two files have
one kind (`duplicate_kind`), or a known file's name is refused by the
document store (`invalid_filename`). An unknown file is named on the run with
its size and discarded, never stored; control characters in its name are
replaced. A known file is kept as a document of the
run (see Files).

The user list (`moss_csv.users`) matches its rows to `moss_users` by
e-mail, ignoring case; a later row of the same e-mail is left out.

- A known user gets phone and `has_bank_account` (`Ja`/`Nein`; another value
  is an important hint and leaves the column as it is); the person gets the
  phone as `moss_phone`.
- A user not in the table is created only from the Moss API: one lookup
  (`GET /v1/users`, read only) with the account chosen on upload, kept to
  active and invited users. Exactly one match creates the user; none or
  several are important hints. Without an account nothing is looked up
  (a hint). A deactivated user is never created (a hint). A created user
  that is Moss's stand-in for a deleted user gets `person_not_needed`.
- The run keeps the account only when a lookup used it.

The cost centers, cost carriers, expense accounts and suppliers
(`Wsjrdp::Sync::MossCsv::MasterRecords`) write only their Moss table, never
a number row, and never add a row:

- A row finds its record by its trimmed code, as Moss has it (no padding),
  among the records of the table (of a dimension: its items) that are
  neither removed nor DELETED. Exactly one match is written; none or
  several are a warning and the row is left out. A later row of the same
  code is an important hint and left out.
- The name and the columns the Moss API fills too take the file's value
  unless its cell is blank. The status is not written.
- Only the file fills: a cost center's or cost carrier's `manager_name`, an
  expense account's `category`, a supplier's `supplier_type` and
  `account_holder_name`; a blank cell clears them.
- The columns of an expense-account or supplier file without a field set
  their key in `other_moss_columns`; a blank cell removes the key, other
  keys stay.
- `manager_person_id` is the one person the manager name names: first and
  last name, else the first word of the first name and the last name,
  ignoring case and spaces. A changed name drops the person; a set person
  of an unchanged name stays.
- Writing takes the lock of the API part of the same table too. The user
  list does the same.
- After writing, the supplier list completes the open supplier creations
  of persons, as the Moss API part does.

## A run

1. **Start** (`Wsjrdp::Sync::Start`), in the request: the run is
   `starting` while it fetches every part, writes the files and plans
   every part; then it is `planned`. When no part
   changes anything, the run ends at once as `unchanged` (only marking the
   rows seen); the page has no buttons then. A part whose plan raises a
   `Wsjrdp::Sync::PartError` is `failed` with its error, and the run goes on
   without it; writing skips it and what depends on it, and the run ends
   `partly_applied`. When anything else fails, the run is `failed`: the
   failing part keeps the error, the others are `skipped`.
2. **Write** (`Wsjrdp::Sync::Apply`): the parts in order, each in its own
   transaction, planned again first. Only the digest shown is written.
   - Another digest: the part is `stale` with the new plan, the run
     `stopped`.
   - An error: the part is rolled back and `failed`, the run `stopped`.
   - Another run already wrote the part with data fetched later: the part
     `failed`, so older data never undoes newer. A lock on the part key
     lets only one run at a time write a part.
3. **After a stop**: go on (stale parts with their new plan; parts that
   depend on a failed one are `skipped`) or cancel (`Wsjrdp::Sync::Cancel`).

Every phase is timed (`Wsjrdp::Sync::Timing`): the run's (`start`,
`apply`) and each part's (`fetch`, `plan`, `apply`), with start, end, duration
and `status` (`succeeded`, `failed` with `error_message`, or `stale` when a
part's plan had changed), in `timings`.

A run's detail is one partial (`fin/sync_runs/_detail`), on its page and
in a row of the runs table, which loads it when the row opens: the core data, „Ablauf“ (the phases), and the
parts as an expandable table (status, changes, rows written, duration, a
badge per notice level). A part opens its notices (each unfolds its
records), its changes and its files. Each part also has a page of its own
(`/fin/sync/runs/:id/parts/:part_id`) with its changes open.

Most notice tables end in a column marked „jetzt“. It shows the records as
they are now, not as the run saw them: a mark of a person or a Moss user,
the status of a number or an account, the name or owner of a number. Where
the reader has the right, the mark is a switch (`Fin::SyncSwitch`) that
changes the record in place.

The changes are a table of their own per part (Aktion, Datensatz, Ziele,
Moss-Status, Hinweise), paged when there are more than 50. One row per record: a Moss user's row also carries the Moss
fields of its person (`ref`). „Datensatz“ links the record once it is in
its table; a Moss master record has no page and links the page of the
number it owns, if any. „Ziele“ says per model what is written: „MossUser neu“,
„Person: 2 Felder neu“, „Person: 1 Feld geändert“, „MossUser unverändert“.
„Moss-Status“ shows only for a master-data part: the status of the Moss
record, or of the owner of a number, once the part is written; the quick
filter „ohne DELETED“ is on by default.
A row opens one group of fields per model; a notice's chip stands at its
field, else below the fields. On the run's page the header and the buttons
are shown, the phases and the parts folded; in a row there are no buttons. The tables come from
`Fin::SyncTables`.

The run ends `applied`, `partly_applied` or `unchanged`, with the rows
written per part and summed up for the run (`stats` → `modified_rows`; the
top-level key leaves room for further figures). Runs may be open side by side.
An error outside a part stops the run; only a request that dies leaves it
`starting` or `applying`.

### Lifecycle and deadline

Every run starts `temporary` (`lifecycle`). A run started as a dry run
(„Nur Probelauf“) becomes `dry_run` once planned: it shows the preview,
marks nothing seen and can never be applied. The first write to the
database makes a run `permanent`, in the same transaction; that is the
first applied part, or marking the rows seen of an `unchanged` run. Only a
run that is `planned` or `stopped` and no dry run **can be applied**.

A `starting` or `applying` run has a `progress_deadline_at`
(`Wsjrdp::Sync::Deadline`). It is set when the run starts or is applied,
and each part fetched, planned or applied moves it on. Settings: `sync:
progress_timeout_minutes` (10) and `deadline_moves_per_part` (true). Past
the deadline the run counts as stuck, its request is taken as dead.

| Case | What is left | Way out |
|---|---|---|
| Start fails (Moss, a part) | `failed`, files so far | delete |
| Start request dies | `starting`, files so far | after the deadline: cancel or delete |
| Write request dies | `applying` | after the deadline: cancel |
| Deletion breaks off | `deleting`, some files | delete again |
| Run nobody needs | `planned`, `stopped`, `cancelled`, `dry_run` | delete, unless permanent |
| Upload refused (no known file, a kind twice, a refused file name) | no run | upload again |

**Delete** (`Wsjrdp::Sync::Destroy`) is for a run that is not permanent and
not busy: it marks the run `deleting`, deletes every file whose name carries
its id (also files it never noted), then its parts and the run itself.

**Clean up** on the overview (`Wsjrdp::Sync::Purge`) shows first what it
deletes, then on confirmation: temporary runs and dry runs older than 90
days, the files of older runs that stay (runs and plans stay), and files
whose run no longer exists. Documents of a run that exists are kept, also
those of a run started during the cleanup.

## API

For the scripts, only with a service token (header `X-Token`) whose acting
person has `:import_finance`; no CSRF token is asked of it. A signed-in
person gets 403. Every answer is JSON (`Fin::SyncApiController`):

| Request | Answer |
|---|---|
| `POST /fin/sync/api/moss_csv/runs` (`files[]`, `dry_run=1`, `account_key`) | 201, the run |
| `POST /fin/sync/api/moss_api/runs` (`parts[]`, `account_key`, `dry_run=1`) | 201, the run |
| `GET /fin/sync/api/runs/:id` | the run |
| `POST /fin/sync/api/runs/:id/apply` (`plan_digest`, `warnings_confirmed=1`) | the run |
| `DELETE /fin/sync/api/runs/:id` | 204 |

The run (`Wsjrdp::Sync::RunSummary`): id, source, status, lifecycle, error,
`can_be_applied`, `can_be_deleted`, `warnings_to_confirm`, `plan_digest`,
stats, discarded files, and per part its key, status, counts, error and
notices (level, code, message, count). Apply writes only if `plan_digest`
is still the run's (`Wsjrdp::Sync::Apply`, `expected_digest`), else 409
`changed`. A refusal is 422 with `{"errors": [{"code", "message"}]}`, plus
`files` for an upload; a file over `max_upload_size_mb` is 413 `too_large`;
an unknown run is 404.

## Tables

- `wsjrdp_sync_runs`: source, the credential read with
  (`credential_source` DB, ENV or YAML; `credential_kind`, `account_key`,
  `credential_id` -- NULL for an override), `selected_parts`, `status`,
  `lifecycle`, `progress_deadline_at`, who
  started, confirmed and confirmed the warnings, when, `error_message` (only
  when it failed or stopped), timings, stats.
- `wsjrdp_sync_run_parts`: part key, position, status, times
  (`fetch_started_at`, `applied_at`; the end of each phase is in `timings`),
  the plan shown, its digest, counts, file entries (name, size, SHA-256),
  when the files were deleted, `error_message` (only when it failed),
  timings, stats.

Both have `additional_info`; every column that may be NULL says so.

Last start and write of a part: `WsjrdpSyncRunPart.last_started_at(key)`,
`.last_applied_at(key)`.

## Files

Raw data never goes into the database. Each part has data files and a meta
file (requests and answers, secrets cut out), flat in
`<wagon>/private/sync/` (backed up with `private/`; in tests `tmp/sync/`):

```
20261123T142501Z_run-42_moss_api.organisation_structure.users.data-users.json
20261123T142501Z_run-42_moss_api.organisation_structure.users.meta.json
```

The name starts with the run's start in UTC, so an old file is known by
name. A file is checked against its SHA-256 before use.

„Aufräumen“ deletes them (see Lifecycle and deadline).

An uploaded file is a document of the run (`Wsjrdp::Sync::Uploads`, key
`sync_upload`, secondary key its kind, readable by `finance`) in
`sync/run/<id>/` of the document store. It stays `temporary` and goes with
the run until the run turns permanent; then it is permanent too
(doc/wsjrdp/documents.md).

## Moss

`Wsjrdp::Moss::Client` reads every page of a list: `list` gives a
`Wsjrdp::Moss::List` that keeps its own `total_items`, so searches with
other filters do not mix; `each` and `all` are short for it. Query and
body are named (`params:`, `body:`); a search by POST (`method: :post`)
pages in its body. The client renews its token before it runs out or
once after a 401, and keeps every request and answer in its transcript. A run reads with the newest usable version of the chosen
`moss_api` account, whether its scope is `read` or `write`; it asks for
read tokens only.

The client keeps a read token and a write token apart. Each call says
which one it needs: `get` defaults to read, `post`, `put` and `patch` to
write, and `scope:` overrides that, e.g. for a search that is a POST but
only reads. A write token is fetched only when the account's `scope` is
`write`; `write` includes `read`. A token whose scope, as Moss names it,
does not cover the scope asked for is refused.

Every call is tried again after a 429 (twice, after `Retry-After`, at
most 10 seconds). A GET and a POST with a read token are also tried again
after no answer or 502/503/504 (after 1, 2 seconds); any other write that
got no answer or a 5xx raises `Wsjrdp::Moss::UnclearOutcome`, as Moss may
have done it. Every other error means Moss did not.

Moss counts a call against the rate limit of its token's scope (a search
by POST with a read token against `read`). When an answer says none are
left, the next call with that scope waits until the window resets, at
most a minute; a longer wait raises instead.

Every call takes `headers:` for headers of its own, e.g. `moss-trace-id`;
they cannot replace `Authorization`, `Accept` or `Content-Type`. `post`
returns the answer's body and its `Location` header, where Moss names a
new record. A `Wsjrdp::Moss::Error` keeps each of Moss's errors
in `problems`, with `type` and `pointer` (the field at fault).

AI agents never start a run (it calls Moss) unless the user asks for it.
A CSV run calls Moss only for a lookup, and only with an account chosen.
