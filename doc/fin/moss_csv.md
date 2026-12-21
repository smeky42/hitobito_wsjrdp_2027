# Reading Moss CSV files

`Wsjrdp::MossCsv.read(bytes, filename:)` reads a file exported from Moss
and tells what it is. It answers a `Wsjrdp::MossCsv::Result`, or raises
`Wsjrdp::MossCsv::Error` when the file cannot be read. The error message
is German and meant for the finance team; `reason` names the case as a
symbol.

## Encoding

Decided by rule, never guessed:

1. A UTF-8 BOM at the start: UTF-8 (`:utf8_bom`). The Moss card list
   has one.
2. Else, if all bytes are valid UTF-8: UTF-8 (`:utf8`). Most Moss
   exports.
3. Else Windows-1252 (`:cp1252`). The Moss user list and DATEV files.

The five bytes Windows-1252 leaves undefined (0x81, 0x8D, 0x8F, 0x90,
0x9D) are an error. So is UTF-16; Moss never sends it.

## Delimiter

Comma, semicolon or tab, whichever occurs most often in the header line
outside double quotes. None of them, or a tie, is an error. LF, CRLF and CR
line ends all work.

## Rows

Headers and values lose surrounding spaces. An empty value stays `""`.
Empty lines are skipped. A file with no header line (empty, or blank lines
only) is an error (`empty`). If a column title occurs twice, the first column
counts; the title is listed in `duplicate_columns`.

`rows` holds one hash per line, keyed by the kind's field names, and only
the fields whose column the file has. A missing optional column therefore
has no key, an empty value has `""`. Columns the kind does not use are
listed in `ignored_columns`.

## Kinds

A kind lists its fields, each with every column title Moss uses for it
(English and German) and whether it is required. A file is of a kind when
its header has a column for every required field. No match gives kind
`nil`: an unknown file is a normal result, with `row_count` but no rows.
More than one match is an error.

| Kind | Required fields | Optional fields |
| --- | --- | --- |
| `moss_users` | `name`, `status`, `email`, `phone`, `team`, `role` | `bank_account` (`Bankverbindung`, German export only) |
| `moss_suppliers` | `number`, `name`, `account_holder_name`, `type` (English titles only) | `status`, `vat_id`, `iban`, `bic`, `currency`, `payment_method`, `expense_account_code`, `cost_center_number`, `cost_carrier_number`, `team_name`, the address; other columns |
| `moss_cost_centers` | `number`, `name`, `status`, `manager` (English titles only) | |
| `moss_cost_carriers` | `number`, `name`, `status`, `manager` (English titles only) | |
| `moss_expense_accounts` | `number`, `name`, `category`, `status` (English titles only) | other columns |

A kind with "other columns" keeps every column without a field in each
row under `other_columns` (`{title => value}`), and does not list them in
`ignored_columns`.

Values stay text as Moss wrote them (`ACTIVE`, `TEAMLEAD USER`, `Ja`).
What they mean is decided by the sync part that uses the file.

To add a kind, add one entry to `Wsjrdp::MossCsv::Kinds::ALL`, an
example to its spec, and a migration that adds its document kind (subject
`WsjrdpSyncRun`, key `sync_upload`, secondary key the kind). Its required fields must not all fit another kind's
header, or such a file becomes ambiguous.
