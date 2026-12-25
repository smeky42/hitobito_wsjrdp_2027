# Hitobito Wsjrdp 2027
This hitobito wagon is the registration for the [German Contingent](https://www.worldscoutjamboree.de).

## Setup Dev Environment

The setup is in [wsj27-anmeldung](https://github.com/wsjrdp/wsj27-anmeldung/tree/wsj27#readme). It is
the umbrella directory for the core, this wagon and `wsjrdp_scripts`. Each of them is a git repository
of its own:

    wsj27-anmeldung/
    ├── bin/                       the command wsj and its programs
    ├── docker/                    images of the containers
    ├── docker-compose.yml         app, webpack, PostgreSQL, Redis and the SMTP server
    ├── .env                       ports and settings of this environment
    ├── hitobito/                  the core, read-only for us
    ├── hitobito_wsjrdp_2027/      this wagon
    ├── wsjrdp_scripts/            Python scripts for administration and finance
    ├── dumps/                     copies of databases, not visible in the containers
    └── worktrees/<name>/          separate environments for features

Do not clone the wagon by itself. Clone `wsj27-anmeldung`, its setup script clones the other
repositories. It also selects the version of the core that this wagon needs.

```bash
git clone git@github.com:wsjrdp/wsj27-anmeldung.git
cd wsj27-anmeldung
bin/wsj-setup --start
```

The app then runs at http://localhost:3000 and shows its mails at http://localhost:1080. The app and
the database run in Docker, on Linux, macOS and Windows with WSL2. The database contains only seed
data. The README of `wsj27-anmeldung` describes the prerequisites and how to copy the production
database.

The command `wsj` controls the environment. Without direnv, write `bin/wsj` in the umbrella directory.

| Command | Effect |
| --- | --- |
| `wsj up`, `wsj down` | Start or stop the app |
| `wsj rails console`, `wsj rails logs` | Open the Rails console or follow the log |
| `wsj test wsjrdp_2027` | Create a new test database and open a shell for the specs of this wagon, for example `rspec spec/models` |
| `wsj worktree new <name>` | Create a separate environment in `worktrees/<name>`, with its own branches, containers and database |
| `wsj help` | Show all commands |

## Wsjrdp 2027 Organization Hierarchy

This hitobito wagon defines the organization hierarchy with groups and roles
of Wsjrdp 2027.

    * CMT < CMT
      * CMT
        * Admin: [:layer_and_below_full, :admin, :finance]
        * Leader: [:layer_and_below_full]
        * CMT: []
        * Finance: [:layer_and_below_full, :finance]
    * Extern < CMT
      * Extern
        * Extern: []
    * IST < IST, CMT
      * IST
        * IST Manager: [:layer_and_below_full]
        * IST: []
    * Unit < CMT
      * Unit
        * Unit Manager: [:layer_and_below_full]
        * Unit Leader: [:group_full]
        * Unit Leader (unbestätigt): []
        * Youth Participant: []

<!-- roles:start -->
(Output of rake app:hitobito:roles)
<!-- roles:end -->


## Local dev overrides (`dev-only-overrides/`)

Local-only tweaks for the development environment live in
[`dev-only-overrides/`](dev-only-overrides/). The files are part of
the repo, but Rails does not load anything from this directory.  Each
override becomes active only once a developer opts in by creating a
symlink at the original path. These symlinks are gitignored. So a
fresh checkout (and any deployment) has none of them active. As a
second line of defense the initializers refuse to boot in production
and are no-ops outside development.

| Override (file in `dev-only-overrides/`) | Symlinked to | Purpose |
| --- | --- | --- |
| `local_dev_only_login_bypass.rb` | `config/initializers/local_dev_only_login_bypass.rb` | Skips the login on `:3000` and acts as the person configured in the optional, gitignored `config/dev_only_settings.local.yml` (`dev_only` → `login_bypass` → `current_user_person_id`; defaults to person 1) — unless a warden session exists (a real sign-in or an impersonation), which stays authoritative. |
| `local_dev_only_file_watcher_macos.rb` | `config/initializers/local_dev_only_file_watcher_macos.rb` | Switches to the polling file watcher: Docker Desktop's macOS bind mounts do not forward inotify events, so the default evented watcher never fires and edited views are served stale until restart. Linked on macOS only. |
| `local_dev_only_impersonate_delay.rb` | `config/initializers/local_dev_only_impersonate_delay.rb` | Shortens the wait before the admin tab's "Imitieren" button can be pressed: linking it in alone brings it down to 1000 ms, and `dev_only` → `impersonate_delay` → `milliseconds` in the same settings file sets any other value (`0` leaves the button ready at once). Without the override the wait is fixed at 3000 ms and no request parameter can change it. |
| `local_db_dump_shim.rake` | `lib/tasks/local_db_dump_shim.rake` | No-op absolute `db:_dump` / `db:_dump_rails` tasks so `rails app:db:migrate:down` run through the `app:` proxy does not abort (the wagons gem references the absolute task name). Schema dumping stays skipped on purpose. |

The file `<override>.txt` next to each override explains it in one or two short
sentences. `bin/wsj-setup` in `wsj27-anmeldung` shows this text and turns
overrides on or off.

To (re-)create all symlinks:

```bash
./dev-only-overrides/create_symlinks.sh
```

The script is idempotent: correct links are left alone, stale links are fixed,
and it refuses to replace a real file at a target path (move that file into
`dev-only-overrides/` first). The file watcher is only linked when running on
Darwin (macOS); the links are relative, so they also resolve inside the Docker
bind mount.

To act as a person other than person 1, create the (gitignored) file
`config/dev_only_settings.local.yml` and restart the app:

```yaml
dev_only:
  login_bypass:
    current_user_person_id: 42
```
