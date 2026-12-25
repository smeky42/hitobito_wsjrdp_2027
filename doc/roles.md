# Roles and permissions

This document covers the hitobito roles defined in this wagon,
hitobito's permission system (permissions → abilities), the wagon's own
permissions and finance tiers, the admin-only role assignment, and the
wagon's `:log` convention.

Unlinked paths (e.g. `app/models/role/types.rb`) are in the hitobito
core, checked out as the sibling directory `../hitobito` in the dev
setup (see [`README.md`](../README.md)).

## The wagon's group and role types

The hitobito core ships **no** group or role types — the
organizational structure is always defined by the wagon, ours in
[`app/models/group/`](../app/models/group/):

| File | Group type | Label (de) | Layer? | Allowed children |
|---|---|---|---|---|
| [`root.rb`](../app/models/group/root.rb) | `Group::Root` | CMT | yes | Unit, Ist, Extern, Root |
| [`unit.rb`](../app/models/group/unit.rb) | `Group::Unit` | Unit | yes | — |
| [`ist.rb`](../app/models/group/ist.rb) | `Group::Ist` | IST | yes | Ist |
| [`extern.rb`](../app/models/group/extern.rb) | `Group::Extern` | Extern | yes | — |

All of them are layers (`self.layer = true`), so each forms its own
permission domain. Roles are nested classes inside their group type
and carry their `permissions` as a class attribute. The German UI
labels live in
[`config/locales/wsjrdp_2027.de.yml`](../config/locales/wsjrdp_2027.de.yml)
(`activerecord.models.group/...`).

### Roles and their permissions

**`Group::Root` (CMT):**

| Role | Label (de) | Permissions | Assignment |
|---|---|---|---|
| `Group::Root::Admin` | Admin | `layer_and_below_full`, `admin`, `impersonation`, `finance_read`, `finance_audit`, `finance`, `contingent_read` | admins only |
| `Group::Root::Leader` | Leader | `layer_and_below_full`, `contingent_read` | — |
| `Group::Root::HeadOfContingent` | Head of Contingent | `layer_and_below_full`, `finance_read`, `finance_audit`, `finance`, `contingent_read` (Leader, Finance, Contingent Reader and Member together, read from those roles) | admins only |
| `Group::Root::ExtendedHeadOfContingent` | Extended Head of Contingent | `finance_read`, `contingent_read` (Finance Reader, Contingent Reader and Member together, read from those roles) | admins only |
| `Group::Root::FinanceReader` | Finance Read | `finance_read` | admins only |
| `Group::Root::ContingentReader` | Contingent Reader | `contingent_read` | admins only |
| `Group::Root::Finance` | Finance | `layer_and_below_full`, `finance_read`, `finance_audit`, `finance`, `contingent_read` | admins only |
| `Group::Root::FinanceManager` | Finance Admin | `layer_and_below_full`, `finance_read`, `finance_audit`, `finance`, `finance_manage`, `contingent_read` | admins only |
| `Group::Root::Member` | CMT | — | — |

Each finance role sits on one [finance tier](#finance-tiers).
`FinanceReader` carries no `layer_*` permission: it grants the finance view
and nothing else, in particular no access to the contingent's people.
"Assignment: admins only" is `Role.admin_only_assignment`, see
[Admin-only roles](#admin-only-roles-roleadmin_only_assignment).

**`Group::Unit` (Unit):**

| Role | Label (de) | Permissions |
|---|---|---|
| `Group::Unit::Manager` | Unit Manager | `layer_and_below_full` |
| `Group::Unit::Leader` | Unit Leader | `group_full` |
| `Group::Unit::UnapprovedLeader` | Unit Leader (unbestätigt) | — |
| `Group::Unit::Member` | Youth Participant | — |

**`Group::Ist` (IST):**

| Role | Label (de) | Permissions |
|---|---|---|
| `Group::Ist::Leader` | IST Manager (MIST) | `layer_and_below_full` |
| `Group::Ist::Member` | IST | — |

**`Group::Extern` (Extern):**

| Role | Label (de) | Permissions | Assignment |
|---|---|---|---|
| `Group::Extern::Member` | Extern | — | — |
| `Group::Extern::FinanceAuditor` | Kassenprüfer\*in | `finance_read`, `finance_audit` | admins only |
| `Group::Extern::FinanceAccountant` | Buchhalter\*in | `finance_read`, `finance_audit`, `finance`, `contingent_read` | admins only |

`FinanceAuditor` is the audit tier for external auditors, `FinanceAccountant`
the write tier for external accountants. Neither holds a `layer_*`
permission, so neither reaches a person's page but one: `finance_audit` opens
the person-level finance views (Beitragsbuchungen, `fin/person_fees`, the
Moss users, teams and departments) and,
read-only, a person's Beitrag page (`show_finance` on the person, below) --
no other page of the people.

`layer_and_below_full` is always **relative to the layer
the role sits in**. A `Group::Root::Leader` holds it on the root layer
(and thus everything below), a `Group::Unit::Manager` only on their
unit layer, a `Group::Ist::Leader` only on the IST layer.

## The hitobito permission system

Two stages: static **permissions** on the role, and dynamic
**abilities** (CanCanCan) mapping permissions to concrete actions and
subjects.

### Group vs. layer

A layer is not a model of its own — every layer *is* a group. A group
type declares `self.layer = true` (default `false`, `Group::Types`).
All groups form one tree (nested set), and every group stores
`layer_group_id`: the id of the closest layer group up the tree,
itself included (`Group::Types#set_layer_group_id`). A layer therefore
consists of one layer group plus all non-layer subgroups down to the
next layer group — a nested layer group starts a **new** permission
domain. `group_*` permissions act on the single group (`*_and_below`:
its subtree, ignoring layer boundaries), `layer_*` permissions on the
whole layer, `layer_and_below_*` additionally on all layers beneath.
Person visibility from above (`visible_from_above`) and the
superior-only group attributes follow the same layer boundaries.

In this wagon every group type is a layer, so each group is its own
permission domain. The actual tree (dev DB, synced with production) is
almost flat: the root group holds all units (A/B/D/E/K series, T1,
plus registration and waiting-list units), the `Group::Ist` groups
"IST Registration", "IST Warteliste" and **BMT**, two `Group::Extern`
groups, and "CMT Warteliste" (a nested `Group::Root`). The only nested
subtree is under "IST Registration": the regional `Group::Ist` groups
IST Süd, IST Süd West, IST West and IST Nord Ost — each again its own
layer. Derived scopes:

- A **Unit Leader** (`group_full`) acts on exactly their one unit
  group; units have no subgroups, so group = layer = one group.
- A **MIST** (`Group::Ist::Leader`, `layer_and_below_full`) acts on
  their own IST group plus all Ist groups nested beneath it: in "IST
  Registration" that includes the four regional groups; in a regional
  group, in "IST Warteliste" or in BMT it is just that one group. BMT
  is a *sibling* of the IST groups, so BMT and IST domains are fully
  disjoint — only root-layer (CMT) roles span both.
- Root-layer roles reach every layer below the root group, including
  "CMT Warteliste". The reverse does not hold: a role *inside* "CMT
  Warteliste" holds its permissions on that nested layer only — it is
  not "on the root layer" for constraints like
  `if_layer_and_below_full_on_root`.

### Permissions

The full set is defined in core `app/models/role/types.rb`
(`Role::Types::Permissions`):

`admin`, `layer_and_below_full`, `layer_and_below_read`, `layer_full`,
`layer_read`, `group_and_below_full`, `group_and_below_read`, `group_full`,
`group_read`, `contact_data`, `approve_applications`, `finance`,
`impersonation`, `see_invisible_from_above`

`PermissionImplications`: each `*_full` permission implies its `*_read`
counterpart. `layer_*` permissions act on the layer of the group holding the
role; `group_*` permissions on the group itself (`*_and_below` variants
include subgroups).

Beware of one stale entry: the core locale still describes a `qualify`
permission that no longer exists in `types.rb`. Do not build on it.

#### Permissions added by this Wagon

The core keeps `Permissions` mutable on purpose (`Style/MutableConstant` is
disabled there with the comment *"Keep mutable to enable extension"*), so a
wagon may add its own. Ours are registered in
[`lib/hitobito_wsjrdp_2027/wagon.rb`](../lib/hitobito_wsjrdp_2027/wagon.rb):

| Permission | Meaning |
|---|---|
| `finance_read` | see the finance data (read tier) |
| `finance_audit` | also see the person-level finance data, still read-only (audit tier) |
| `finance_manage` | administer the finance data (manage tier) |

A new permission needs, in that same `to_prepare` block:

1. **`Role::Permissions`** — `AbilityDsl::Recorder` raises `Unknown
   permission` for anything not listed, and the ability concerns register
   their rules on `include`, so the registration must run before them.
2. **`AbilityDsl::UserContext::GROUP_PERMISSIONS` / `LAYER_PERMISSIONS`** —
   `init_permission_groups` / `init_permission_layers` build their lookup
   only for the permissions listed there. Without the entry,
   `permission_layer_ids(:finance_read)` silently returns `nil`.
3. **i18n** — `activerecord.attributes.role.class.permission.description.*`,
   otherwise the role administration shows a missing translation.
4. **`Role::WRITING_PERMISSIONS`**, if the permission grants writes
   (`finance_manage` is listed, `finance_read` is not). The core only defines
   that constant and does not read it yet; the entry keeps the semantics
   right should it start to.

Registration lives in `to_prepare`, not in an initializer: `Role` is
autoloaded, and a development reload resets the constant — hence also the
idempotence guards.

### Abilities (CanCanCan + AbilityDsl)

What a permission concretely *allows* is defined in the core ability
classes under `app/abilities/` (e.g. `event_ability.rb`,
`person_ability.rb`, `group_ability.rb`) using hitobito's own DSL
(`AbilityDsl::Base`):

```ruby
on(Event) do
  permission(:layer_full).may(:update, :create, :destroy).in_same_layer_if_active
end
```

- `on(Subject)` — which model class the rules apply to.
- `permission(:x).may(:action)` — which permission allows which action
  (`:any` = any logged-in person; `class_side(...)` for class-level
  actions like `index`).
- The final call (`in_same_layer_if_active`, `herself`, `if_admin`, …)
  is a **constraint**: a method on the ability class, evaluated at
  runtime against user and subject. Shared constraints live in
  `app/abilities/ability_dsl/constraints/`; `if_admin` and
  `nobody`/`everybody` in `app/abilities/ability_dsl/base.rb`.
- All rules land in the `AbilityDsl::Store`, keyed by the triple
  **(permission, subject class, action)**. `can?(action, subject)` is
  true as soon as *any* config for one of the user's permissions
  matches.

### Wagon overrides

The wagon hooks into the core abilities via concerns
([`lib/hitobito_wsjrdp_2027/wagon.rb`](../lib/hitobito_wsjrdp_2027/wagon.rb),
e.g. `EventAbility.include Wsjrdp2027::EventAbility`). Wagon blocks
run **after** the core blocks, and the store **overwrites** configs
with the same key (permission, subject, action). This lets the wagon

- revoke core rules: `permission(:group_full).may(:log, …).nobody` in
  [`person_ability.rb`](../app/abilities/wsjrdp_2027/person_ability.rb)
  and `.none` in
  [`group_ability.rb`](../app/abilities/wsjrdp_2027/group_ability.rb),
- add new rules: the `:log` grant on `Event` in
  [`event_ability.rb`](../app/abilities/wsjrdp_2027/event_ability.rb),
  the finance-tier grants in
  [`various_ability.rb`](../app/abilities/wsjrdp_2027/various_ability.rb),
  and `:show_finance` / `:update_finance` on `Group` in
  [`group_ability.rb`](../app/abilities/wsjrdp_2027/group_ability.rb) (see
  [Finance on a group's page](#finance-on-a-groups-page)).

All wagon ability files live under
[`app/abilities/wsjrdp_2027/`](../app/abilities/wsjrdp_2027/).

### Where is this documented?

In the core repo (locally `../hitobito/doc/`, on GitHub
<https://github.com/hitobito/hitobito/tree/master/doc>):

- `doc/architecture/08_konzepte.md` — group/role-type metamodel,
  layers, annotated group-type example ("Group- and Roletypes"
  section).
- `doc/architecture/gems/cancancan.md` — CanCanCan basics (`can?`,
  `authorize!`, `accessible_by`).
- `doc/developer/roles/README.md` — roles; active/ended/future roles.
- `doc/developer/roles/basic_permission_roles.md` — roles with
  `basic_permissions_only` (heavily restricted view).
- Example wagon with a generic structure:
  <https://github.com/hitobito/hitobito_generic>

The wagon also has a guard spec:
[`spec/support/shared_event_ability_examples.rb`](../spec/support/shared_event_ability_examples.rb)
asserts that the `EVENT_ACTIONS` constant exactly matches all actions
configured for `Event` in the ability store, and its shared examples
"only allow event actions" check the allowed **and** the forbidden
list per role (used in
[`spec/abilities/event_ability_spec.rb`](../spec/abilities/event_ability_spec.rb)).

## Finance tiers

A *tier* is a level of finance access. Tiers are ordered, and each one
includes what the tiers below it allow: whoever may edit may also read.
Every tier has a permission of its own, and a role on a tier carries that
permission together with the permissions of the tiers below it, so the
ladder is visible in the role definition. A role's tier is the highest
finance permission it carries.

The order lives in one place, `Wsjrdp2027::FinanceAccess::FINANCE_TIERS`
([`finance_access.rb`](../app/abilities/wsjrdp_2027/finance_access.rb)),
next to the constraints. The actions are granted per finance model in
[`various_ability.rb`](../app/abilities/wsjrdp_2027/various_ability.rb),
and [`spec/abilities/finance_ability_spec.rb`](../spec/abilities/finance_ability_spec.rb)
covers it.

| Tier | Permissions | Constraint | Actions | Roles |
|---|---|---|---|---|
| none | — (the pseudo permission `finance_none`) | — | nothing in the section | everybody without a finance permission |
| read | `finance_read` | `if_finance_read` | `show`, except on `AccountingEntry` | `Root::FinanceReader`, `Root::ExtendedHeadOfContingent` |
| audit | `finance_read`, `finance_audit` | `if_finance_audit` | read's, plus `log` and `show` on `AccountingEntry` | `Extern::FinanceAuditor` |
| write | `finance_read`, `finance_audit`, `finance` | `if_finance_write` | audit's, plus `create`, `update` | `Root::Finance`, `Root::HeadOfContingent`, `Root::Admin`, `Extern::FinanceAccountant` |
| manage | `finance_read`, `finance_audit`, `finance`, `finance_manage` | `if_finance_manage` | write's, plus `admin_finance`, `manage` | `Root::FinanceManager`, once picked for the session |

`finance` is the core's own permission, reused as the write tier. The
ability actions are named after what they do, on the finance models as on a
person: `show_finance` from the audit tier up -- a person's Beitrag page,
read-only (`Person::FeeController` admits whoever may `edit` the person, and
otherwise asks for `show_finance`), with the view of a person with `log`
there: issues, planned plans and reductions, histories, comments --,
`update_finance` from the write tier up, `admin_finance` and
`destroy_finance` at the manage tier.

An Umbuchung (`WsjrdpInternalTransfer`, a transfer between the
contingent's own accounts) has its own block: the read and the audit tier
see it as usual, but the write tier may already do everything the manage
tier may -- `create`, `update` and `destroy`
(`Wsjrdp2027::FinanceAccess::INTERNAL_TRANSFER_ACTIONS`). A transfer only
links statement rows the write tier works on anyway, and destroying one
keeps the rows. A service token gets the same per scope (`internal_transfer`
in `Wsjrdp2027::TokenAbility::FINANCE_ACTIONS`), capped by its acting
person. [`spec/abilities/internal_transfer_ability_spec.rb`](../spec/abilities/internal_transfer_ability_spec.rb)
covers it.

`AccountingEntry` is not in the read tier. All the financial aspects are
exposed through other models, so nothing is hidden from a finance view
perspective; showing `AccountingEntry` could expose additional
non-financial personal data. The audit tier does get it, reading the
Beitragsbuchungen is what it is for.

The action lists repeat to build the ordering of the tiers. The
ability store is keyed by `(permission, subject, action)`, so a role
only matches the rules of the permissions it actually holds; a role
with `finance` but without `finance_read` would not get `show`
otherwise.

`manage` is CanCanCan's wildcard. It covers every action on the subject,
`destroy` included, so the manage tier has full access and the other actions
in that row only spell out the intent.

`log` separates the read tier from the audit tier as in this wagon
`log` is the gate for a privileged view (see
[below](#the-log-convention-in-hitobito_wsjrdp_2027)).

The constraints are not bound to the root layer, so the finance roles work
inside a nested group too. Self-assignment is prevented elsewhere: every
finance role is `admin_only_assignment`.

The gate for the finance section is `show`, so every writing action
authorizes on its own.  The `before_action :authorize_action` of the
`Fin::` controllers asks for `show` only; anything that writes carries
its own `authorize!`. The views ask the same question before they
render a control: `can?(:update, …)`, and `#permitted_attrs` answers
`[]` without the write tier.

`:import_finance` on `Group` (class side, `if_finance_write`) opens the
Synchronisation (`/fin/sync`): from the write tier up, the external
`FinanceAccountant` included. A service token gets it with `finance:write`,
capped by its acting person. `:configure_finance` (below) stays Admin and
the manage tier only.

### Finance on a group's page

A group's page carries a "Finanzen" tab with its own sub-tabs. Two actions on
`Group` are used to limit access: `:show_finance` is required to see and open
the tab and its pages, `:update_finance` is the gate for anything that edits
there beyond the regular finance tier restrictions. The rules are in
[`group_ability.rb`](../app/abilities/wsjrdp_2027/group_ability.rb):

| Permission | Constraint | Actions |
|---|---|---|
| `group_full` | `in_same_group` | `show_finance`, `update_finance` |
| `layer_and_below_full` | `if_finance_group_show` | `show_finance` |
| `layer_and_below_full` | `if_finance_group_update` | `update_finance` |
| `finance_audit` | `if_finance_audit` | `show_finance` |
| `finance` | `if_finance_write` | `show_finance`, `update_finance` |
| `finance_manage` | `if_finance_manage` | `show_finance`, `update_finance` |

What the two actions actually open is the group's **Buchhaltung** tab: its cost
centers as chips, and below them the group's DATEV bookings — the Buchungen
table of `/fin/bookkeeping/bookings`, pinned to those cost centers and reduced
to the columns and filter attributes a group needs. A row leads to that
booking's page on the group's own route
(`/groups/:id/finance/bookkeeping/bookings/:id`), which shows the booking
through the central detail partial with the group's field list: date,
description, the amount (with its Soll/Haben written out, and the original
amount beside it on a foreign-currency booking), Konto and Gegenkonto, the two
cost centers, whether it belongs to the unit's budget, the comment meant for
the group and the two Belegfelder — the last three only where they carry
something, since the reading page leaves an unset field away. The sub cost
center is the finance team's breakdown and stays off the group's pages
altogether: neither the list, nor the pane, nor either page names it.
"Unit-Budget?" is the exception and always stands: its value is resolved from
the booking's own flag, else its two accounts, else the default, so there is no
unset state to hide (see [`doc/fin/unit_budget.md`](fin/unit_budget.md)). It is
also one of the columns the group's bookings table shows from the start. The
bookkeeping
internals stay out — the
raw DATEV fields, the Sphäre, the Buchungs-GUID, the internal comment and the
Verknüpfungen block, which leads into `/fin` and to a participant's fee data.
Nothing on either page links into the Finanzen section.

With `:update_finance` on the group one of those fields becomes editable:
`user_comment`, the group's own "Notizen" on a booking, shown right under the
description with a help line; URLs in them are links, the helpdesk's ticket
keys only for a viewer with `:log` on the booking (the audit tier and up).
`is_unit_budget`,
`secondary_cost_center_number` and `sub_cost_center_number` move money between
(sub) cost centers and stay with the finance team on `/fin`, whatever a group
may do to its own bookings; a payload carrying one of them — or the number of a
new sub cost center — is refused as a whole and nothing is written. Reading is
gated on `:show_finance` alone, so the audit tier reads the pages and is offered
no control that would answer 403.

Editing happens on a **page of its own**
(`/groups/:id/finance/bookkeeping/bookings/:id/edit`), which the same
`:update_finance` gates: the audit tier is turned away at the page rather than
at the save, and the reading page shows the way there only to whoever may take
it. Creating a sub cost center beside its select is `/fin`'s edit page alone:
the number field follows `sub_cost_center_number`, and a host that does not
offer that field does not offer the number either.

`group_full` is group-bound: a `Group::Unit::Leader` works on their own unit.
The two `layer_and_below_full` constraints hold when the permission sits in a
layer of the group's hierarchy that is not a `Group::Root` — a
`Group::Unit::Manager` on their unit, a `Group::Ist::Leader` on the IST layer
including the IST groups nested in it — or when the group is listed with the
matching token in the person's `finance_group_ids`. The root layer is taken out
of the layer part, so a `Group::Root::Leader` reaches a group's finance pages
only through that field, while `Root::Admin`, `Root::Finance` and
`Root::FinanceManager` keep their access through their finance tier.

`additional_info["finance_group_ids"]` on a person is a JSON object that maps a
group id to the actions the person may take on that group's page:

```json
{"8": "show,update", "12": "show"}
```

The keys are group ids as strings, the value a comma-separated list of tokens;
whitespace around a token is ignored. `show` grants `:show_finance`, `update`
grants `:update_finance`, and an `update` without a `show` opens nothing,
because every page is gated on `:show_finance`. The field is only effective for
people who hold `layer_and_below_full` somewhere; for anybody else it has no
effect. `Person#finance_group_actions(group)` reads the tokens for one group.

The field is edited on **Finanzen → Verwaltung → Gruppen-Finanzzugriff**
(`/fin/admin/finance_groups`), the only editor there is. That page is open to
Admin and to the manage tier, gated on the class-side action
`:configure_finance` on `Group` (`class_side(:configure_finance)
.if_admin_or_finance_manage`), so a `FinanceManager` reaches it once they pick
the manage tier for the session. It offers the groups that are units or IST
groups and not waiting lists (`Group.finance_configurable`) and the people the
field works for — an active `Group::Root::Leader`, `Group::Unit::Manager` or
`Group::Ist::Leader` (`Person.finance_group_candidates`); an entry somebody
else already carries is still listed and can be removed there. The page also
marks an entry whose actions the person already holds through a role or a
tier. It edits in two stages: every add, level change and removal is collected
locally, the summary above the table counts them, and one "Anwenden" hands the
whole round over as a single PATCH carrying the change list — either all of it
passes and is written, one version per person whose entries really differ, or
nothing is. See [`doc/navigation.md`](navigation.md) → §8.

Changes of the field are versioned: a model save goes through the store key and
lands in the person's `update` version like a column of its own, and the scripts
write a version row of the same shape. The person log renders such a change per
group — one line per group whose tokens differ, with `show` as "Anzeigen" and
`update` as "Bearbeiten" — through
[`Wsjrdp2027::PaperTrail::VersionDecorator`](../app/decorators/wsjrdp_2027/paper_trail/version_decorator.rb),
covered by
[`spec/controllers/person/log_finance_group_ids_spec.rb`](../spec/controllers/person/log_finance_group_ids_spec.rb).

The finance tiers are not layer-bound, so they answer the same on every group.
`finance_read` alone grants nothing here: the read tier sees no group's finance
pages. The [finance cap](#the-finance-cap) applies.

`additional_info["cost_center_numbers"]` on a GROUP is the other half of the
group's finance data: an array of cost-center numbers, the cost centers the
group's Buchhaltung tab names. Numbers are alphanumeric strings, never just
digits. The list is assigned explicitly on **Finanzen → Verwaltung →
Gruppen-Kostenstellen** (`/fin/admin/group_cost_centers`), behind the same
`:configure_finance` gate and for the same set of groups; nothing derives it
from a group's name or code. `Group#cost_centers` reads the records, and every
number has to exist in `wsjrdp_cost_centers` before it is stored. Seeing the
list needs no finance right at all — it is part of the group's own page. The
group's log lists a change of the field per number, one line for every number
added and one for every number gone.


## The finance cap

A person may choose to exercise less than their roles grant. The session can
carry a ceiling on the finance tier; every tier above it is taken out of the
person's permission set before the `Ability` is built. A `FinanceManager`
capped at `finance_read` sees the finance pages as a `FinanceReader` does,
to check what a lower tier gets or to work without the write and manage
controls when they are not needed.

Two tiers are special. The lowest, `none`, is the pseudo permission
`finance_none`. Nobody
holds it — it is the name for holding none of the finance permissions, so
that "no finance rights" can be named, compared and *chosen*. Capping at it
takes every finance tier away, which is how somebody with finance rights
looks at the section the way a person without them sees it, and it is what
`UserContext#finance_tier` answers for everybody else rather than nothing at
all.

The highest, `manage`, is *elevated*: a role may grant it, but nobody
exercises it unasked. Without a pick the **default tier** applies, the
highest tier up to the ceiling that is not elevated, so a `FinanceManager`
works at the write tier until they raise themselves for the session. Three
tiers therefore describe a session, and only the pick is ever stored:

| | |
|---|---|
| by roles | the ceiling, from the role permissions |
| default | what applies unasked: `Wsjrdp2027::FinanceCap.default_for` |
| effective | the pick, never above the ceiling; the default without one |

Because the default is derived on every request and never written anywhere,
a role change takes effect on the next request and needs nothing kept in
step. The session holds a pick and nothing else: no code path writes that key
on its own, and a pick the roles no longer cover is dropped on read, as an
unknown one is.

The cap only subtracts: it can never grant a tier the roles do not
hold, and a `FinanceReader` capped at `finance_manage` stays a
reader. This makes it safe to honour client-chosen values. It touches
nothing but the finance tiers, and it is scoped to the one `Ability`
it was passed to (`Ability.new(person, max_finance_permission: …)`
from `ApplicationController#current_ability`); an ability built
anywhere else, in a job, in `TableDisplay`, for another person's
rights, is never capped.

`Ability#define_instance_side` only defines rules for the permissions in
`UserContext#all_permissions`, and every finance constraint reads that same
set, so removing a tier there removes its rules everywhere without any
ability class knowing about the cap (`Wsjrdp2027::FinanceCap`, `::Ability`,
`::UserContext`, `Wsjrdp2027::Concerns::SessionSettings`). The
group/layer lookups follow. The core builds its `UserContext` with the user
alone, so the cap reaches it through a thread-local that lives as long as
the `Ability` constructor.

Limits: the root superuser bypasses the whole DSL (`can :manage, :all`), so
a cap has no effect on root; and database scopes that read roles directly
(`accessible_by`, `visible_from_above`) are not narrowed, so a list may
still show rows whose page the cap then refuses.

### Impersonating from the admin tab

The tab's person search reaches two wagon endpoints, and both act for the
person who actually **logged in** — `origin_user` first, the current person
only when no impersonation runs. `Wsjrdp::ImpersonationQueryController`
(GET `/wsjrdp/impersonate/people`) looks people up, and
`Wsjrdp::ImpersonationController` (POST `/wsjrdp/impersonate`) performs the
switch, ending a running impersonation before starting the next one.

That is the whole reason both exist. The core's `Person::QueryController`
and `Person::ImpersonationController` ask `current_person`, which while
impersonating is the impersonated person: they may neither query people nor
impersonate anybody, and the core's own controller refuses a switch outright.
The lookup inherits from the core controller and overrides nothing but
`#current_ability` and `#limit_by_permission`, so the search columns, the
three-character minimum, the result limit and the typeahead JSON stay the
core's, and the endpoint answers one question only: whom may the actor
impersonate.

### The admin tab and the menu of the development setup

In development, `wsj27-anmeldung` adds its own menu to the pages. For
whoever may see the admin tab, the two show each other:

- A hidden button with `data-wsj-menu-item` becomes an entry of that menu.
  It shows or hides the admin tab.
- A click on an element with `data-wsj-menu-toggle`, an entry of the admin
  tab, shows or hides that menu. The entry is visible only if `<html>` has
  the attribute `data-wsj-menu`, which that menu sets.

## Admin-only roles (`Role.admin_only_assignment`)

Some role types grant powerful permissions and must only be assigned
by CMT admins. They mark themselves with `self.admin_only_assignment =
true` (a wagon `class_attribute` on `Role`, added by
`Wsjrdp2027::Role`): `Group::Root::Admin` and every role that grants a
finance tier. The rules, enforced by *general* constraints in
`Wsjrdp2027::RoleAbility` (specs:
`spec/abilities/role_ability_spec.rb`):

* Only people with the `:admin` permission (`user_context.admin`) may
  **create** or **update** such a role — this also covers the roles
  controller's type-change path, which authorizes `:create` on the new
  role.  There is no "own role" exemption here, so **self-assignment
  is impossible**: a Leader or Finance person cannot grant themselves
  a finance tier.
* Only admins may **destroy**/**terminate** such a role of ANOTHER person;
  one's own role is not restricted by the wagon rule (destroying one's own
  permission-GIVING role stays blocked by the core's
  `not_permission_giving`).
* Future admin-only role types just set `self.admin_only_assignment =
  true` in their class definition — no ability change needed.
* The role-type dropdown on the person page hides admin-only types
  from non-admins automatically: the core's
  `GroupDecorator#possible_roles` filters every type through
  `can?(:update, type.new(group:)) || can?(:create,
  type.new(group:))`, so UI visibility and enforcement both derive
  from the same general constraints — there is no second list to
  maintain. (Not every role UI does this — e.g. the event role
  dropdown only rejects `restricted?` — but person roles are covered.)

When adding a general constraint in a wagon, mind that the ability DSL
stores exactly ONE general constraint per `(subject, action)`
(`AbilityDsl::Store#add` is last-wins), so a wagon `general(:action)`
silently REPLACES the core's general for that action. Re-include the
core condition in your constraint method — see
`admin_only_role_creation_guard` (`group_not_deleted_or_archived`) and
`admin_only_role_destruction_guard` (`not_permission_giving`) in
`Wsjrdp2027::RoleAbility`.

Ability changes take effect only after an app restart:
`AbilityDsl::Store` loads the whole rule configuration once per
process and caches it (`@configs ||= load`), so the dev reloader does
not pick up edited ability classes. Restart the rails container before
verifying manually (e.g. via impersonation).


## The contingent pages: `:contingent_read` and `:contingent_write`

The pages under Kontingent (overview `/contingent`, `/contingent/cmt`,
`/contingent/ist`) and their main menu item are gated by the action
`:show_wsjrdp_contingent` on `Group.root`
([`wsjrdp_2027/group_ability.rb`](../app/abilities/wsjrdp_2027/group_ability.rb)):

```ruby
permission(:contingent_read).may(:show_wsjrdp_contingent).all
```

- `:contingent_read` and `:contingent_write` are the wagon's own role
  permissions, registered in
  [`lib/hitobito_wsjrdp_2027/wagon.rb`](../lib/hitobito_wsjrdp_2027/wagon.rb)
  like the finance tiers; `:contingent_write` implies `:contingent_read`
  (`Role::PermissionImplications`). No action uses `:contingent_write` yet.
- The permission counts wherever the role sits (a role in a nested group
  such as CMT Warteliste too). The rule allows the action on every group;
  the pages ask for it on the root group only.
- Holders: `Group::Root::Admin`, `Group::Root::Leader`,
  `Group::Root::HeadOfContingent`, `Group::Root::ExtendedHeadOfContingent`,
  `Group::Root::ContingentReader`, `Group::Root::Finance`,
  `Group::Root::FinanceManager` and `Group::Extern::FinanceAccountant`. A role
  gets access by listing the permission in its `self.permissions`.

## The `:log` convention in `hitobito_wsjrdp_2027`

In core, `:log` is the **change-log** action (PaperTrail): the log tab
of groups (`group/log#index`) and people
(`person/log#index`). Accordingly, core grants `:log` only to the
full-access permissions (`layer_full`, `layer_and_below_full`,
`group_full`, `group_and_below_full`).

Beyond that, `hitobito_wsjrdp_2027` uses `can?(:log, subject)` as a
generic gate for a **"privileged/internal view of this
subject"**. Examples:

- internal person/group fields:
  [`app/views/people/_attrs.html.haml`](../app/views/people/_attrs.html.haml),
  [`app/views/groups/_fields_wsjrdp_2027.html.haml`](../app/views/groups/_fields_wsjrdp_2027.html.haml),
  [`app/views/contactable/_fields.html.haml`](../app/views/contactable/_fields.html.haml)
- person tags, uploads, fee data:
  [`app/views/person/tags/_tag.html.haml`](../app/views/person/tags/_tag.html.haml),
  [`app/controllers/person/upload_controller.rb`](../app/controllers/person/upload_controller.rb),
  [`app/controllers/person/fee_controller.rb`](../app/controllers/person/fee_controller.rb)
- finance models: `:log` starts at the audit tier in
  [`various_ability.rb`](../app/abilities/wsjrdp_2027/various_ability.rb);
  the read tier does not get it (see [Finance tiers](#finance-tiers))
- person-level fee list: `fin/person_fees` authorizes `:log` (not `:show`), so
  the read tier sees no person's fee data; the section's overview `fin/fees`
  carries no data and stays at `:show`

Who may `:log` what (core grants plus wagon overrides):

| Subject | may `:log` | effectively in this wagon |
|---|---|---|
| `Person` | `layer_full` / `layer_and_below_full` in the person's layer; wagon revokes `:any` (herself) and `group_full` | CMT Admin/Leader/Finance (everywhere), Unit Manager (own unit), IST Manager (IST layer) — **not** Unit Leader |
| `Person`: `show_deregistration`, `update_deregistration` (deregistration page) | as `:log` on a person | the same people |
| `Group` | as core, but wagon revokes `group_full` | `can?(:log, Group.root)` ⇒ only CMT roles with `layer_and_below_full` |
| finance models (`AccountingEntry`, …) | the audit tier and up, on any layer | every finance role except `FinanceReader` |
| `Event` | `layer_and_below_full` on the root layer (the grant below) | CMT Admin/Leader/Finance |

The root superuser (`can :manage, :all`, see core `ability.rb`) may
always do everything regardless.

## Example: Effect of the `:log` grant on `Event`

[`app/abilities/wsjrdp_2027/event_ability.rb`](../app/abilities/wsjrdp_2027/event_ability.rb)
adds:

```ruby
permission(:layer_and_below_full).may(:log).if_layer_and_below_full_on_root
```

Before, `Event` had **no** `:log` config at all — `can?(:log, event)` was
`false` for every regular user. Now:

- **Who:** `if_layer_and_below_full_on_root` (core `event_ability.rb`)
  checks for `layer_and_below_full` **on the root layer** ⇒
  `Group::Root::Admin`, `Group::Root::Leader`,
  `Group::Root::Finance`. Unit Managers and IST Managers hold
  `layer_and_below_full` on their own unit/IST layer and are therefore
  **excluded**. (A separate grant via the `admin` permission would be
  redundant: the only role with `admin` is `Group::Root::Admin`, which
  holds `layer_and_below_full` on the root layer anyway.)
- **On what:** the constraint only checks the user, not the event —
  the grant applies to **every** event, whatever layer it belongs to.
- **Visible effect:** there is no event log tab or route (as of core
  2.5.7); `:log` on `Event` is purely the gate convention from
  section 3. It is consumed by the wagon's event-form overrides, which
  hide the "advanced" fields behind `if can?(:log, entry)`:
  - [`app/views/events/_additional_fields.html.haml`](../app/views/events/_additional_fields.html.haml):
    `globally_visible`
  - [`app/views/events/_application_fields.html.haml`](../app/views/events/_application_fields.html.haml):
    `external_applications`, `participations_visible`, `priorization`,
    `automatic_assignment`, `waiting_list`, `requires_approval`, `signature`,
    `signature_confirmation` (+ text), `applications_cancelable`,
    `display_booking_info` (each only where the event type uses the attribute)

  Without the grant these fields were hidden from **everyone** (except
  the root superuser); with it, CMT Admin/Leader/Finance can see and
  edit them again.
- **Specs:** the guard spec "EVENT_ACTIONS has complete list of
  actions"
  ([`spec/support/shared_event_ability_examples.rb`](../spec/support/shared_event_ability_examples.rb))
  requires `:log` in `EVENT_ACTIONS`. In
  [`spec/abilities/event_ability_spec.rb`](../spec/abilities/event_ability_spec.rb)
  the "CMT leader" context covers the grant positively (`:log` in the
  `allowed:` list, for unit and IST events). The "unit manager" and
  "IST leader (MIST)" contexts guard the constraint: both roles hold
  `layer_and_below_full` on their own layer and may do almost
  everything with their own layer's events — but `:log` stays in the
  forbidden list. For all other roles `:log` lands in the shared
  examples' negative check automatically.
