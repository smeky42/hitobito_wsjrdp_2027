# AGENTS.md — hitobito_wsjrdp_2027

Guidance for AI coding agents (Cursor, Codex, Claude Code, …) working in this
Hitobito wagon. Claude Code also reads `CLAUDE.md`; keep cross-tool rules here.

# Code Comments and documenting code

Comments in code mostly age poorly. Please use the following framework
to decide how to document changes:
1. First and foremost, **make the code speak for itself**. Methods,
   variables and specs MUST be split and named to be self-explanatory.
2. Add documentation to the dedicated places: `doc/` in the wagon.
3. Prefer commit messages to code comments, because a git blame is
   more telling and easier to research than figuring out the
   cross-repo code state back when a comment was written. Match the
   style and length of other, human-made commits (the ones without a
   `Co-Authored-By` to an agent). No figures of speech, just objective
   facts in short form. AVOID more than 1 commit line + 3 lines of
   commit message. In many cases only 1 commit line.
4. Only if the information is directly about the class / method being
   commented, only if it can't be expressed through the above means of
   documentation adequately, and only if it is relevant every single
   time a piece of code is read, forever: Only then create a
   comment. Even then, only include the information that isn't covered
   in the other docs locations, and don't mention the other docs
   locations either. If a decision is detailed in an issue, it will
   already be referenced in the commit message, so no need for
   rephrasing or linking.

**Guiding Principles** for writing documentation and especially the
rare comments:
- NEVER reference comments, method names or implementation locations
  from other files. These will be outdated very quickly.
- NEVER narrate, retell or even mention earlier versions or decisions
  from previous iterations in the conversation history, or how it used
  to be implemented. Any documentation must be written as if this was
  the first ever implementation, and understandable by anyone without
  any history, context or memories.
- When there are other comments in the touched files already, any new
  comments MUST be shorter and rarer than the existing ones. MAXIMUM
  BREVITY.

# Language of commit messages, comments and documentation

These rules apply to commit messages and to comments. For
documentation, use them as guidance: a longer sentence or an
explanation is fine if it helps the reader.

- ALWAYS write in English.
- Also use English for terms that the app shows in German. This includes
  bookkeeping terms, role names, page titles and all other labels.
  Examples: "personal account" for Kreditor, "ledger account" for
  Sachkonto, "cost center" for Kostenstelle, "booking" for Buchung.
- Use a German term only if it has no fixed English form. Put it in
  quotes.
- Write simple technical English. Use ASD-STE100 Simplified Technical
  English as a guide. Follow its main rules about 80% of the time:
  - Write short sentences. Use 20 words or fewer.
  - Write one topic in each sentence.
  - Use the active voice.
  - Use the simple present or the simple past tense.
  - Use common words. Give each word one meaning only.
  - Use the same word for the same thing every time.
  - Do not use idioms, figures of speech or filler words.
  - Use "the" and "a" when they make a sentence clearer.

# Writing tests (specs)

The whole suite must stay fast. Write few specs, and cheap ones. Measured
cost per example: standalone ~2 ms, model/domain/helper ~5–10 ms,
controller without views ~7 ms, controller with `render_views` ~70 ms,
request spec ~300 ms (one request alone ~140 ms).

- **Logic goes where it is cheap to test.** Put business rules in a model
  or PORO and spec them there, standalone where possible. Spec a
  formatter in a helper spec, not through a rendered page.
- **Pages: controller specs without views.** Check status, redirect,
  assigns and what was saved. Use `render_views` only when the view
  itself decides something, and then check that decision, not the
  markup.
- **Request specs only for the stack:** routing, middleware, sign-in by
  token, JSON APIs. Never for a page a controller spec can cover.
- **One request per example.** Do not walk list, detail, update and
  reload in one example.
- **No layout or wording checks:** no CSS classes, headings, exact texts
  or translations. Do not spec plain Rails behavior (presence,
  associations) or private methods.
- **One example per rule or branch**, not per input variant. Checks on
  the same setup share one example with `aggregate_failures`.
- **Cheap setup.** Fixtures before `Fabricate`/`create`; `build`/`new`
  when the database adds nothing. Use `let`, not `let!`, unless every
  example needs the record. Logic blocks do not live in a page spec's
  file, under its setup. Share unchanged costly setup per group with
  `let_it_be`/`before_all` (test-prof). Start such a group with
  `before_all(setup_fixtures: true) {}`: otherwise the shared records
  are wiped when fixtures load later, and fixture accessors like
  `groups(:root)` fail inside them. A fixture object is shared by all
  `before_all` blocks of a file and stays changed in memory after their
  rollback: call `people(:x).reload` before changing it there.
- **Small comparison tests.** A brute-force or random cross-check keeps
  its sizes small enough to run well under 0.1 s.
- **Measure.** Run touched spec files with `--profile 10`. Rework every
  example above 0.25 s.
- **Clean up touched files.** When you edit a spec file anyway, also
  turn its page checks into controller specs without views or into unit
  specs, merge duplicates, drop layout checks, and delete examples a
  unit spec already covers. Keep permission specs, the credentials
  golden-vector spec and the URL-encoding specs. Mention the deletions
  in one line of the commit message.


# Project overview

## Documentation

How-to guides — authoritative, follow them:

- [`doc/using_thirdparty_gems.md`](doc/using_thirdparty_gems.md) — the golden
  rule that gemspec dependencies are **not** auto-required, and how to add and
  `require` a third-party gem in this wagon.
- [`doc/navigation.md`](doc/navigation.md) — how the main nav, the left
  sub-navigation (`fin/_left_nav` + `nav` helper), Sheets (controller→sheet
  resolution, `parent_sheet`, `always_render_parent`) and Tabs fit together, plus
  a step-by-step recipe for adding a new Finanzen section with tabs.
- [`doc/wsjrdp/url_encoding.md`](doc/wsjrdp/url_encoding.md) — how we encode URL query params:
  leave RFC 3986-legal, non-special characters (`! $ ' ( ) * , ;` and `~`)
  **unencoded** for readable URLs, and how each JS/Ruby encoder behaves. **Rule
  (security-critical, no exceptions):** the `%XX`→literal "relax" step must be
  encapsulated together with the encode step in one helper, so it is never run on
  a string that may contain a raw `%`. Any new/copied such helper must be
  extensively tested and documented — read the doc before touching query-string
  building or percent-decoding.
- [`doc/wsjrdp/date_input.md`](doc/wsjrdp/date_input.md) — the one helper for
  typed dates, `Wsjrdp::DateInput`: ISO `YYYY-MM-DD` and German `D.M.YYYY` /
  `D.M.YY`, nothing else (no `Date.parse` fragments). Use it for every date
  read from a form, a parameter or a file.
- [`doc/wsjrdp/instant_input.md`](doc/wsjrdp/instant_input.md) — its sibling
  for typed instants, `Wsjrdp::InstantInput`: ISO 8601 only, UTC unless a
  zone is given, a bare date is 00:00 UTC. Use it for every instant read
  from a form, a variable or a file.
- [`doc/wsjrdp/liquid_templates.md`](doc/wsjrdp/liquid_templates.md) — texts
  from Liquid templates, for example for mails (`Wsjrdp::LiquidTemplate`:
  Jinja-like, strict, our German filters).
- [`doc/wsjrdp/credentials.md`](doc/wsjrdp/credentials.md) — the credential
  store under `Wsjrdp::Credentials`: the stage keys
  (`HITOBITO_CREDENTIAL_KEYS`, no committed key outside `test`, and never
  under `RAILS_ENV=production`), sealing each secret field by itself, the
  golden-vector spec that is **never** repaired by making new texts, the
  kinds, the table `wsjrdp_credentials` and its states, the write paths
  `Deposit`, `Change` and `Rekey`, the lookup `Wsjrdp::Credentials.fetch`,
  and the overrides (`HITOBITO_CREDENTIAL__…` variables, then the
  git-ignored `config/wsjrdp_credentials.local.yml`, then the database),
  and the admin pages with their reveal of a value.
  Rule: nothing ever prints a value or a key. Read it before touching
  anything that stores or reads a password or API key.
- [`doc/fin/money_conventions.md`](doc/fin/money_conventions.md) — the house standard
  for monetary amounts across the finance tables: currency axes
  (`base_*`/`transaction_*`), signed vs unsigned storage (`debit_credit`
  indicator vs signed account-perspective amounts, the `signed_` prefix rule),
  exchange-rate direction, account-type classification and the Generalumkehr
  sign semantics. Read it before adding or renaming any money column.
- [`doc/wsjrdp/expandable_table.md`](doc/wsjrdp/expandable_table.md) — the shared
  `shared/_expandable_table` widget used across Finanzen (the Buchungen list, the
  Buchhaltung summaries, both reconciliation tables): expandable per-row detail,
  paging, sortable headers, the column hamburger, row selection, filters, detail
  nesting, and the `prefix` namespacing that lets several tables share one page.
- [`doc/wsjrdp/transaction_picker.md`](doc/wsjrdp/transaction_picker.md) — the
  shared picker for bank and Moss transactions inside a form (filters, server
  search, the tray of hidden fields), and how to put it into another form.
- [`doc/favicon/README.md`](doc/favicon/README.md) — the favicon and apple
  touch icon, their SVG sources and how to rebuild them, and the line colour
  and application-name label of each stage.
- [`doc/fin/internal_transfers.md`](doc/fin/internal_transfers.md) — Umbuchungen
  (transfers between own accounts): the model and its legs, the detection rule
  and its 10-day window, the marks on a leg, the pages, the rights and the
  import API the scripts call with a service token.
- [`doc/fin/sync.md`](doc/fin/sync.md) — the Synchronisation from Moss:
  parts and their keys, the CSV uploads, the owner of a number (the link
  step of the master-data parts), a run (preview, confirmation, stops, dry
  run, delete), the JSON API for the scripts, tables and the raw-data
  files. Read it before adding a part.
- [`doc/fin/personal_accounts.md`](doc/fin/personal_accounts.md) — the
  Kreditoren: DATEV and Moss fields side by side, which source writes which
  table, bank details from the owner supplier, the link to a person, and
  creating a supplier in Moss from a person's page.
- [`doc/fin/master_numbers.md`](doc/fin/master_numbers.md) — the four
  number tables (cost centers, cost carriers, ledger accounts, personal
  accounts) and the Moss tables that own their numbers, the number format
  and length, and the number `status` with how pages show it.
- [`doc/fin/moss_csv.md`](doc/fin/moss_csv.md) — the reader of Moss CSV
  exports, `Wsjrdp::MossCsv`: how encoding, delimiter and kind are decided,
  and how to add a kind of export.
- [`doc/fin/detail_partials.md`](doc/fin/detail_partials.md) — the kit behind a
  finance record's detail partial (`fin_detail` with `Fin::AttrFormatContext`,
  `Fin::DetailValue`, `Fin::DetailBuilder`): the formatter lookup
  `fin_format_<model>_<attr>`, i18n labels, the three layouts, blank handling, the
  raw jsonb blocks, the page header, and the recipe for putting a further finance
  model onto it. Read it before writing or changing a `fin/*/_detail` partial or
  one of its formatters.

Design records — living documents; read for context, but the code is the source
of truth (parts may be proposal-only or already superseded):

- [`doc/fin/bookkeeping_schema_review.md`](doc/fin/bookkeeping_schema_review.md) — the
  `datev_bookings` / ledger-account / cost-center / supplier schema decisions
  (some applied, the association plan still a proposal).
- [`doc/wsjrdp/generic_filter_builder.md`](doc/wsjrdp/generic_filter_builder.md) — the shared
  model for the generic CNF filter builder behind the table's `filter:` config.
- [`doc/roles.md`](doc/roles.md) — the wagon's group/role types and their
  permissions, how the hitobito permission/ability system works, the wagon's
  `can?(:log, …)` "privileged view" convention, and what the `:log` grants on
  `Event` do.
- [`doc/fin/moss_data_model.md`](doc/fin/moss_data_model.md) — how Moss (getmoss.com) data
  is exported and imported into Hitobito: entities (DE/EN), extraction paths
  (API / CSV-Builder+SFTP / ad-hoc / DATEV), the per-entity field reference
  (the unified `moss_transactions` / `moss_expenses` / `moss_bookings` tables), incl. how DATEV bookings link back to Moss,
  and the tables of the Moss master records with the sources of their columns.
- [`doc/fin/sub_cost_centers.md`](doc/fin/sub_cost_centers.md) — the
  Hitobito-owned `wsjrdp_sub_cost_centers` table and its `WsjrdpSubCostCenter`
  model, linked to a cost center by number and outliving it.
- [`doc/fin/unit_budget.md`](doc/fin/unit_budget.md) — whether a booking
  belongs to a unit's budget: the three-step rule (the booking's own flag, else
  its two accounts, else the default), the source that travels with the value,
  and the one SQL definition the rows, the filter and the sort share.

See `../AGENTS.md` for the dev-environment setup.

## Moss (getmoss.com)

- **Never call the Moss API.** Do **not** perform any Moss API request (no
  `POST /oauth2/token`, no `/v1/...` calls, no live requests to
  `public-api.getmoss.com`) — not even read-only ones, and not for testing.
  API access uses real production credentials against real financial data.
- **The Moss MCP server is not the Moss API.** The rules in this section
  cover only direct requests to the Moss API. Tools of a connected Moss MCP
  server may be used.
- **Do** read the **local OpenAPI spec** at
  [`doc/moss/openapi_spec/`](doc/moss/openapi_spec/)
  as the authoritative source for endpoints and field schemas.
- **Browsing the developer docs is allowed** on the domain
  `https://developers.getmoss.com/` only (stay on that domain). The per-operation
  pages follow `https://developers.getmoss.com/api/<operation-in-kebab-case>`
  (e.g. `.../api/search-bank-transactions`); use WebFetch to read them.
- See `doc/fin/moss_data_model.md` → "How to extract information from the Moss docs" for
  the extraction method and the same rules.

## Ruby environment on the macOS host (direnv & friends)

Host-side Ruby tooling (`bundle exec rubocop`, `gem`, `ruby`) uses ONE
project-local gem store: `.bundle/ruby/3.3.0` in this wagon
(gitignored; `3.3.0` is the RubyGems API version — the same for every
Ruby 3.3.x). Three mechanisms address it and must stay in sync:

- `.bundle/config` in this wagon (`BUNDLE_PATH: .bundle` plus the
  charlock_holmes ICU build flags): every `bundle …` uses the store,
  independent of any shell environment. **`bundle exec` is therefore always
  the safest way to run tools.**
- `.ruby-version` (3.3.14) and `.rbenv-gemsets` (project gemset pointing at
  the store, plus `-global`) at the umbrella checkout root (the directory
  above this wagon): every rbenv **shim** call gets the right Ruby and the
  store even without direnv.
- `.envrc` (direnv, also at the umbrella root): exports `GEM_HOME` (store)
  and `GEM_PATH` (store + rbenv base — the base is the fallback so bundler
  itself stays findable) and puts the rbenv shims first in `PATH` — covers
  bare `gem`/`ruby` calls.

Notes for AI agents (non-interactive shells do not load direnv on their own):

- A PreToolUse hook may direnv-load Claude's shells, but it evaluates the
  `.envrc` at the shell's **starting** directory: `cd <this tree> && …`
  started elsewhere gets the wrong environment. Run from within this tree,
  or prepend `eval "$(direnv export bash 2>/dev/null)"` after the `cd`.
- Without direnv, plain `gem`/`ruby` may resolve to a non-rbenv Ruby
  (Homebrew). Use `bundle exec`, or call the shims explicitly
  (`~/.rbenv/shims/gem`, `~/.rbenv/shims/ruby`).
- Never run `gem cleanup` or `bundle clean` (both delete gems from the
  store), and never `bundle update` here — the wagon `Gemfile.lock` is
  derived from the container lock (see `../bin/_hit/test/env`,
  which re-adds the `arm64-darwin` platform after copying it).

# Running tests (specs)

**DANGER — read before any `rspec` run:** the test database resolves as
`RAILS_TEST_DB_NAME || RAILS_DB_NAME || "hitobito_test"`. In the dev container
`RAILS_DB_NAME=hitobito_development` is set, so running rspec without
`RAILS_TEST_DB_NAME` points the test env at the **development DB**, and
Rails' test-schema maintenance may drop/reload it. Always set BOTH
`RAILS_TEST_DB_NAME` and `RAILS_DB_NAME` to the dedicated test DB and add
`DISABLE_TEST_SCHEMA_MAINTENANCE=1`.

`spec/spec_helper.rb` stops if the name does not contain `test`. Do not bypass this check. It does
not cover rake tasks or specs without `spec_helper`.

**Verify the target DB before you write anything.** Do not trust the env
vars — ask Rails which database it actually resolved, using the exact same
`docker exec -e …` prefix you are about to run the specs with:

```bash
docker exec -e RAILS_ENV=test -e RAILS_DB_NAME=hitobito_test_wsjrdp_2027 \
  -e RAILS_TEST_DB_NAME=hitobito_test_wsjrdp_2027 -e DISABLE_TEST_SCHEMA_MAINTENANCE=1 \
  wsj27-anmeldung-rails-1 bash -lc \
  'cd /usr/src/app/hitobito && bin/rails runner "puts ActiveRecord::Base.connection.current_database"'
```

It must print `hitobito_test_wsjrdp_2027`. Anything else (especially
`hitobito_development`) means: stop, fix the variables, do not run rspec.

⚠️ Pass every `-e` flag literally. Collecting them in a shell variable
(`PRE='-e A=1 -e B=2'; docker exec $PRE …`) silently breaks under **zsh**,
which does not word-split variables: docker then sees one bogus argument,
drops the whole environment and the container defaults win — i.e. you are on
the **development DB**. This is exactly what the dry run above is for; it
catches the mistake before anything is written.

Infrastructure facts, so you do not probe blindly:

* The Postgres container is **`wsj27-anmeldung-postgres-1`**; inside the app the
  host is **`postgres`** (NOT `db` — `psql -h db` fails and can look like "the
  database does not exist").
* List the databases / check a migration state without touching Rails:

  ```bash
  docker exec wsj27-anmeldung-postgres-1 psql -U hitobito -lqt | cut -d'|' -f1
  docker exec wsj27-anmeldung-postgres-1 psql -U hitobito -d hitobito_test_wsjrdp_2027 \
    -tAc "SELECT MAX(version) FROM schema_migrations"
  ```
* After a spec run, sanity-check the dev DB (row counts of the tables you
  care about) — cheap, and it catches an accidental hit immediately.

Wagon specs use the dedicated DB **`hitobito_test_wsjrdp_2027`**, normally
created by `bin/hit test wsjrdp_2027` (see `../bin/_hit/test/env`).
Manual bootstrap if it is missing or stale: create the DB, run core
`rake db:migrate`, then `rake app:wagon:migrate` from the wagon (its trailing
`wagon:schema_dump` enhance step errors — harmless, migrations are applied).
The test DB may sit on an **older migration state** than dev (e.g. after
migrations were renumbered, or after an unmerged migration was edited in
place); with `DISABLE_TEST_SCHEMA_MAINTENANCE=1` that is fine as long as the
tables the specs touch already have their final shape.

**Bringing the test DB up to date** (verified recipe — it is much faster than
re-running hundreds of migrations, and it reproduces exactly what `schema.rb`
describes):

1. Run the dry run above; it MUST print the test DB.
2. Load the schema (from the **core** directory, which owns `db/schema.rb`):

   ```bash
   docker exec -e RAILS_ENV=test -e RAILS_DB_NAME=hitobito_test_wsjrdp_2027 \
     -e RAILS_TEST_DB_NAME=hitobito_test_wsjrdp_2027 -e DISABLE_TEST_SCHEMA_MAINTENANCE=1 \
     wsj27-anmeldung-rails-1 bash -lc 'cd /usr/src/app/hitobito && bundle exec rake db:schema:load'
   ```

   This rebuilds every table exactly as `schema.rb` defines it — including
   wagon tables whose (unmerged) migration was edited in place.
3. `db:schema:load` does **not** clean up `schema_migrations`: stale rows stay
   and renamed versions are missing, so Rails would consider those migrations
   pending. Reconcile the list with the files in `db/migrate/`:

   ```bash
   docker exec wsj27-anmeldung-postgres-1 psql -U hitobito -d hitobito_test_wsjrdp_2027 -c \
     "UPDATE schema_migrations SET version='<new>' WHERE version='<old>';"
   ```

   Then compare both sides — they must match one to one:

   ```bash
   docker exec wsj27-anmeldung-postgres-1 psql -U hitobito -d hitobito_test_wsjrdp_2027 -tAc \
     "SELECT version FROM schema_migrations WHERE version >= '20260828000100' ORDER BY version"
   ls db/migrate/ | grep -oE '^[0-9]+'
   ```
4. Re-run the specs; finally re-check the dev row counts.

Two equivalent runners, verified to produce identical results. Both start
from the wagon directory (the core `Wagonfile` skips wagons when
`RAILS_ENV=test`; the wagon under test loads via its own `Gemfile`).

In the dev container:

```bash
docker exec -e RAILS_ENV=test -e RAILS_TEST_DB_NAME=hitobito_test_wsjrdp_2027 \
  -e RAILS_DB_NAME=hitobito_test_wsjrdp_2027 -e SKIP_INIT=1 \
  -e DISABLE_TEST_SCHEMA_MAINTENANCE=1 -e DISABLE_SPRING=1 -e NO_COVERAGE=1 \
  wsj27-anmeldung-rails-1 bash -c \
  'cd /usr/src/app/hitobito_wsjrdp_2027 && bundle exec rspec spec/models'
```

On the macOS host (talks to the docker postgres via the mapped port):

```bash
RAILS_ENV=test RAILS_TEST_DB_NAME=hitobito_test_wsjrdp_2027 \
RAILS_DB_NAME=hitobito_test_wsjrdp_2027 RAILS_DB_HOST=127.0.0.1 \
RAILS_DB_PORT=5432 RAILS_DB_USERNAME=hitobito RAILS_DB_PASSWORD=hitobito \
DISABLE_TEST_SCHEMA_MAINTENANCE=1 DISABLE_SPRING=1 NO_COVERAGE=1 \
bundle exec rspec spec/models
```

Gotchas:

- `spec/spec_helper.rb` auto-requires every file in `spec/support/**`; some
  define top-level guard examples (e.g. `EVENT_ACTIONS` in
  `shared_event_ability_examples.rb`) that run — and can fail — in every
  invocation, unrelated to the specs you targeted.
- Ability specs assert against the combined core+wagon permission state, so
  **uncommitted changes in the (read-only) core checkout** show up as spec
  failures here. Check `git status` in `../hitobito` before chasing them.
- Feature specs (`spec/features`, Capybara) need compiled webpack assets and
  chromium — run them in the container via the
  `bin/hit test wsjrdp_2027` flow (webpacker builds the assets on first need),
  not on the host.
- Some specs are deliberately **standalone**: they `require_relative` a pure
  PORO instead of booting Rails, precisely so the full test boot can never be
  pointed at a shared DB (see `spec/domain/wsjrdp/relaxed_url_query_spec.rb`).
  Prefer that style for dependency-free modules. Caveat: our POROs declare
  themselves compactly (`module Wsjrdp::Foo`), which only resolves once the
  parent constant exists — a standalone spec has to `module Wsjrdp; end`
  before the `require_relative`, otherwise it dies with
  `uninitialized constant Wsjrdp`.
- A green static check is NOT a green test for anything using ActiveRecord
  associations: `left_joins(:foo)` is a symbol, so a renamed association only
  blows up at runtime. Run the specs after renaming associations.

# Before committing

Run RuboCop with safe autocorrect from the wagon root and make sure it
passes:

```bash
bundle exec rubocop -a .
```

- `-a` applies **safe** autocorrections only. Do **not** use `-A`
  (unsafe fixes can change behavior) unless a human reviews the
  result.
- The working tree must be **offense-free** before you commit.
- `require:` → `plugins:` deprecation warnings can come from the
  upstream (read-only) core config and are harmless — ignore them.
