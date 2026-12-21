# Numbers of the master data

Four tables hold the numbers of the bookkeeping, one row per number:

| Number table | Moss table that can own a number |
|---|---|
| `wsjrdp_cost_centers` | `moss_dimension_items` of the cost-center dimension |
| `wsjrdp_spheres` (cost carriers) | `moss_dimension_items` of the cost-carrier dimension |
| `wsjrdp_ledger_accounts` | `moss_expense_accounts` |
| `wsjrdp_personal_accounts` | `moss_suppliers` |

A number row holds DATEV and Hitobito values. Moss values live in the Moss
table. `moss_uuid` names the one Moss record that owns the number; only the
Synchronisation and the supplier completion set it (doc/fin/sync.md, "Owner
of a number"). Bookings join by number.

## Number format

A regular number is letters and digits only. A special number starts with
ASCII punctuation; none exists today. A CHECK constraint
(`chk_<table>_number_format`) and the model allow nothing else.

The Sachkontenlänge is the setting `fin.ledger_account_number_length` (5 in
SKR 42). A personal-account number has one digit more; a creditor starts with
7–9, a debitor with 1–6. A ledger account must not look like a
personal-account number. These length rules live in the models only.

## Status

`status` on the four number tables and on `wsjrdp_sub_cost_centers`:

| Value | Meaning |
|---|---|
| `active` | in use; offered in selection menus |
| `deactivated` | deactivated in Moss |
| `deleted` | deleted in DATEV or Moss, kept in Hitobito |

- The master-data lists show `active` numbers by default. A quick filter of
  three icons (filled, half, empty circle) chooses the statuses; „Standard“
  goes back to active. The status column shows the same icon.
- Selection menus and the overview figures offer only `active` numbers. A
  booking does not make a number show. The booking filters offer every
  status.
- The Moss status of the owner is an optional column and filter of the
  lists, hidden by default. A removed owner counts as `DELETED`.
- The edit form sets `status` on any row: the write tier `active` or
  `deactivated`; deleting and undeleting need the manage tier.
- The Synchronisation changes `status` only when the owner's Moss status
  changes; a booked number stays `active`.
  See doc/fin/sync.md. A new row from DATEV or from Moss starts `active`.

## DATEV seen at

`datev_seen_at` (UTC) is the creation time of the newest DATEV file that
contained the number. The DATEV import scripts write it. No page shows it.
