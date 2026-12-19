# Navigation, Sheets & Tabs (Hitobito + Wagon)

Wie hängen **Hauptnavigation** (oben), **linke Unter-Navigation** und **Tabs**
zusammen, und wie fügt man einen neuen Bereich mit Tabs hinzu? Konkret am
Beispiel des **Finanzen**-Bereichs und der Erweiterung um **Moss**.

Kurzfassung: Ein **Sheet** ist die Rails-seitige Beschreibung einer Seite
(Titel, linke Nav, Tabs, Elternseite). Für jeden Controller wird per Namens­
konvention ein Sheet gewählt. Das Sheet rendert links die Unter-Navigation
(ein Haml-Partial) und oben die **Tabs**.

## 1. Hauptnavigation (oben) — `NavigationHelper`

Core-Datei: `app/hitobito/app/helpers/navigation_helper.rb` mit `NavigationHelper::MAIN`
(Array von Einträgen). Der Wagon patcht das in
[`app/helpers/wsjrdp_2027/navigation_helper.rb`](../app/helpers/wsjrdp_2027/navigation_helper.rb):

- Entfernt ungenutzte Einträge (`:invoices`, Core-`:groups`) und fügt eigene ein
  (`WSJRDP_MAIN_GROUPS`, `WSJRDP_MAIN_FIN`, `WSJRDP_MAIN_CONTINGENT`) an
  definierten Positionen (`MAIN.insert(...)`).
- Jeder Eintrag ist ein Hash: `label:` (i18n), `url:` (Pfad-Helper-Symbol),
  `icon_name:`, `if:` (Sichtbarkeit, z. B. `->(_) { can?(:show, WsjrdpFinAccount) }`),
  `active_for:` / `inactive_for:` (siehe §3, gleiche Matching-Logik).

Der **Finanzen**-Haupteintrag `WSJRDP_MAIN_FIN` zeigt auf `fin_path`
(die Übersichtsseite `/fin`); da alle Finanzseiten unter `/fin` liegen,
genügt `active_for: %w[fin]`.

Die Übersichtsseite `/fin` zeigt pro Bereich eine **Karte**: Icon, ein Satz zum
Zweck des Bereichs (`fin.areas.<key>.purpose`), die Quicklinks zu seinen Tabs
und zwei bis drei Kennzahlen (`Fin::OverviewFigures`). Links schreibt sie keine
von Hand: `Fin::OverviewHelper#fin_areas` leitet Bereichslink und Quicklinks aus
den `tab`-Deklarationen der `Sheet::Fin::*`-Sheets ab (§5); nur Icon und
Locale-Key stehen in `Fin::OverviewHelper::AREAS`. Der „Übersicht"-Tab wird
dabei am Label-Key `fin.tabs.overview` erkannt und weggelassen, weil er den
Bereichslink verdoppelt; ein Bereich ohne Übersicht-Tab (Konten & Wallets,
Verwaltung) verlinkt seinen ersten Tab. Ein neuer Tab in einem Sheet erscheint
damit von selbst auf `/fin`. Ein Bereich, dessen Tabs **alle** verborgen sind,
bekommt keine Karte — so bleibt die Verwaltung, deren beide Tabs die Bedingung
`can?(:configure_finance, Group)` tragen, für alle anderen von `/fin` weg.

Unter dem Quicklink „Konten" listet die Karte eingerückt jedes Konto der
Konten-Seite mit seinem aktuellen Saldo
(`Fin::OverviewHelper#fin_accounts_with_balance`; die Salden kommen aus zwei
gruppierten SQL-Summen — eine je Art von Kontoauszugszeile —, damit die Seite
nicht jede Transaktion und jede Buchung nach Ruby lädt). Hinter jedem
Quicklink und hinter jedem dieser Kontolinks steht das kleine
Neuer-Tab-Icon (`wsjrdp_newtab_link` aus `Fin::LabeledRowsHelper`); die
Kartenüberschrift, die auf den Bereich selbst zeigt, bleibt ohne.

## 2. Linke Unter-Navigation — `fin/_left_nav` + `nav`-Helper

Das Sheet rendert links ein Partial (siehe §4). Für Finanzen ist das
[`app/views/fin/_left_nav.html.haml`](../app/views/fin/_left_nav.html.haml):

```haml
%ul.nav-left-list
  = nav t("fin.nav.overview"), fin_path
  = nav t("fin.nav.accounts"), wsjrdp_fin_accounts_path, %w[fin/acc fin/tx]
  = nav t("fin.nav.payments"), fin_payments_path,       %w[fin/payments fin/direct_debit_payment_infos]
  = nav t("fin.nav.fees"),     fees_path,                %w[fin/fees fin/person_fees fin/payment_plans fin/individual_payment_plans fin/fee_reductions]
  = nav t("fin.nav.moss"),     moss_path,                %w[fin/moss]
  = nav t("fin.nav.accounting"), bookkeeping_path,       %w[fin/bookkeeping]
  = nav t("fin.nav.reconciliation"), reconciliation_path, %w[fin/reconciliation]
  = nav t("fin.nav.controlling"), controlling_path,      %w[fin/controlling]
  - if can?(:import_finance, Group)
    = nav t("fin.nav.sync"), fin_sync_path,               %w[fin/sync]
  - if can?(:configure_finance, Group) || can?(:show, WsjrdpPaymentReference)
    = nav t("fin.nav.admin"), fin_admin_path,             %w[fin/admin]
```

Der Übersichts-Eintrag braucht keine Fragmente (`current_page?` matcht
`/fin` exakt). Jeder andere Eintrag listet **nur seine eigenen** Pfad-Fragmente
— alle Seiten seines Bereichs, nicht mehr —, deshalb kommt keiner ohne
`inactive_for` in die Quere (§3).

Zwei Einträge haben eine Bedingung: die Verwaltung für Admins und die
Manage-Stufe, weil ihre Seiten den Finanzen-Bereich selbst konfigurieren (§8),
und die Synchronisation ab der Schreibstufe (`:import_finance`), weil sie Daten
aus Moss in die Datenbank schreibt ([`doc/fin/sync.md`](fin/sync.md)).

Die **Reihenfolge im Partial = Reihenfolge im Menü**. „Moss" steht zwischen
Beiträge und Buchhaltung, weil die `nav`-Zeile dort steht.

## 3. Wann ist ein Nav-Eintrag „aktiv"? — `section_active?`

Core `NavigationHelper#nav(label, url, active_for = [], inactive_for = [])` setzt
die CSS-Klasse `is-active`, wenn `section_active?` true ist:

```ruby
current_page?(url) ||
  (active_for.any?   { |p| request.path =~ %r{/?#{p}/?} } &&
   inactive_for.none?{ |p| request.path =~ %r{/?#{p}/?} })
```

- `active_for`/`inactive_for` sind **Pfad-Fragmente als Regex** gegen
  `request.path`. `fin` matcht `/fin`, `/fin/moss`, `/fin/acc` …; `fin/moss`
  matcht `/fin/moss` und `/fin/moss/transactions`.
- **Wichtig bei verschachtelten Pfaden:** Ein zu breites Fragment leuchtet auch
  auf fremden Seiten — `fin` allein würde auf jeder Finanzseite matchen und
  bräuchte `fin$ fin/moss fin/bookkeeping fin/reconciliation …` als
  `inactive_for`. Regel in `fin/_left_nav`: **jeder Eintrag listet nur die
  Fragmente seiner eigenen Seiten** (`fin/acc fin/tx` für Konten & Wallets,
  `fin/fees fin/person_fees fin/payment_plans fin/individual_payment_plans fin/fee_reductions` für Beiträge, …), dann ist kein
  `inactive_for` nötig. Wer doch ein breiteres Fragment braucht, nimmt jeden
  Unterpfad mit eigenem Menüpunkt in dessen `inactive_for` auf.
- **Neue Fragmente gegen die Nachbarn prüfen:** Es ist ein reiner
  Teilstring-Match, also darf `fin/acc` z. B. keinen Pfad eines anderen
  Bereichs treffen (`/fin/bookkeeping/ledger_accounts` enthält kein `fin/acc`,
  passt also). `/fin/ae` (Beitragsbuchungen) und `/fin/pn`
  (Pre-Notifications) hängen unter der Person und tauchen in dieser Nav
  bewusst nirgends auf.

## 4. Sheets — Auswahl je Controller & Rendering

Core: `app/hitobito/app/helpers/sheet/base.rb`. Das aktuelle Sheet kommt über den
`sheet`-Helper (`Sheet::Base.current(self)`), gewählt **per Controller-Name**:

```ruby
# Sheet::Base.controller_sheet_class
controller.class.name.gsub("Controller", "").underscore.singularize.camelize.prepend("Sheet::")
```

Also: `Fin::MossController` → `Sheet::Fin::Moss`,
`Fin::MossTransactionsController` → `Sheet::Fin::MossTransaction`
(**singularisiert**: `moss_transactions` → `moss_transaction`),
`Fin::MossBookingsController` → `Sheet::Fin::MossBooking` (dessen `index` ist
der Moss-Tab „Buchungen“ unter `/fin/moss/bookings`; die Seite einer Buchung
`/fin/moss/bookings/:id` lässt den Tab als Unterpfad leuchten),
`Fin::MossExpensesController` → `Sheet::Fin::MossExpense` (die Seite einer
Ausgabe `/fin/moss/expenses/:id`; `Sheet::Fin::Moss` lässt dort
„Transaktionen“ und den Unter-Tab der Art leuchten),
`Fin::BookkeepingController` → `Sheet::Fin::Bookkeeping`.

Weitere Sheet-Bausteine:

- `parent_sheet` (`class_attribute`): verschachtelte Seite; das Eltern-Sheet
  liefert Titel-Kontext, linke Nav und Tabs.
- `always_render_parent` (Wagon-Konvention, eigenes `class_attribute`): auf einer
  Detailseite trotzdem die Eltern-Tabs/-Nav rendern.
- **`index`-Sonderfall:** In `sheet_for_controller` gilt: hat das Controller-Sheet
  ein `parent_sheet` **und** die Action ist `index`, wird direkt das **Eltern**-Sheet
  benutzt. → Listen-/Index-Seiten laufen unter dem Bereichs-Sheet (mit den Tabs),
  Detailseiten (`show`) unter dem Kind-Sheet.
- `left_nav?` (→ true) + `render_left_nav` (→ `view.render("fin/left_nav")`)
  schalten die linke Unter-Nav ein. Nur das **Bereichs-Sheet** braucht das;
  Kind-Sheets erben es über `parent_sheet` (Core `render_left_nav` delegiert an
  `root`).

## 5. Tabs — `tab`-Deklaration im Sheet

Im Sheet deklariert, oben auf der Seite gerendert:

```ruby
tab "fin.tabs.overview", :moss_path, no_alt: true
tab "fin.tabs.transactions", :moss_transactions_path
```

- Args: i18n-Label-Key, Pfad-Helper-**Symbol**, Options.
- **Label als Symbol = Helper-Methode.** Ist das erste Argument ein Symbol statt
  eines i18n-Keys, ruft der Core die gleichnamige **Helper-Methode** mit dem
  Sheet-Entry als einzigem Argument auf und gibt deren Rückgabewert an `link_to`
  (`Sheet::Tab::Renderer#label`); ein `html_safe`-String wird also als **HTML**
  gerendert. Die Quicklinks auf `/fin` (§1) nutzen dasselbe Label.
- `no_alt: true` = **exakter** Pfad-Match (nur `current_page?`), damit die
  „Übersicht" nicht auch auf den Unterpfaden (`…/transactions`) leuchtet.
- Ohne `no_alt` ist ein Tab auch auf Unterpfaden aktiv (z. B. `transactions`
  auf `/fin/moss/transactions/:id`).
- **Eine zweite Tab-Leiste.** Ein Sheet kann unter seinen Tabs eine eigene
  Leiste rendern, indem es `render_tabs` überschreibt. `Sheet::Fin::Accounts`
  zeigt so unter „Konten" erst „Alle" (`/fin/acc/all`, alle Transaktionen aller
  Konten; dorthin führt „Konten"), dann die Konten selbst. Moss zeigt so auf
  den Transaktionsseiten die Unter-Tabs
  „Alle" (`/fin/moss/transactions`) und die vier Arten (Kartenzahlungen,
  Erstattungen, Rechnungen, Einzahlungen); oben bleibt „Transaktionen" aktiv.
  Diese Unter-Tabs sind keine `tab`-Deklarationen, darum fehlen sie in den
  Quicklinks auf `/fin`.
- **Ein Tab braucht keinen eigenen Controller.** Die vier Art-Tabs sind
  dieselbe Liste wie „Alle", auf eine Art festgelegt: eigene Routen
  (`/fin/moss/invoices` …) auf `moss_transactions#index` mit der Art als
  **Routen-Default** (`kind: "MossInvoice"`), also ein Pfad-Helper je Tab —
  das Muster der Anlässe/Kurse-Tabs von Hitobito (`events#index` mit
  `type: 'Event::Course'`). Der Controller liest die Art aus
  `request.path_parameters` und legt sie als versteckten Fix-Slot des
  Tabellen-Filters fest (`Fin::MossTransactionsController::KIND_TABS`).

## 6. Rezept: neuer Finanzen-Bereich mit Tabs (wie „Moss")

1. **Routes** (`config/routes.rb`, im `scope "fin", module: "fin"`):
   ```ruby
   get :moss, path: "moss", to: "moss#index", as: "moss"
   resources :moss_transactions, path: "moss/transactions", only: [:index, :show]
   ```
2. **Controller** je Tab (`app/controllers/fin/…`), abgeleitet von
   `Fin::FinController`, mit `before_action :authorize_action` und
   `authorize!(:show, <Modell des Bereichs>)` -- die Moss-Controller fragen
   `MossTransaction`, die Buchhaltung `DatevBooking`.
3. **Bereichs-Sheet** `Sheet::Fin::Moss` (`app/helpers/sheet/fin/moss.rb`):
   `tab …`-Zeilen, `left_nav?` → true, `render_left_nav` → `"fin/left_nav"`,
   `title`. Dieses Sheet bedient zugleich den Übersichts-Controller
   (`Fin::MossController` → `Sheet::Fin::Moss`).
4. **Kind-Sheet** je weiterem Controller
   (`app/helpers/sheet/fin/moss_transaction.rb`): innerhalb `class Fin::Moss`
   verschachtelt, `parent_sheet = Sheet::Fin::Moss`, `always_render_parent = true`,
   `title`.
5. **Linke Nav** (`app/views/fin/_left_nav.html.haml`): `nav`-Zeile an der
   gewünschten Position einfügen, mit den Pfad-Fragmenten **aller** Seiten des
   Bereichs (`fin/acc fin/tx` bei „Konten & Wallets") — und prüfen, dass keines
   davon in einen Nachbar-Bereich hineinmatcht (§3).
6. **i18n** (`config/locales/wsjrdp_2027.de.yml`): `fin.nav.<key>` und
   `fin.tabs.<key>` ergänzen (`fin.tabs.overview` existiert bereits).
7. **Views** (`app/views/fin/<controller>/index.html.haml`, ggf. `show.html.haml`)
   mit `#main`-Wrapper.

**Namens-Fallstricke:**
- Controller `Fin::MossTransactionsController` → Sheet **singular**:
  `Sheet::Fin::MossTransaction`.
- Auch der Übersichts-Controller eines Bereichs wird singularisiert:
  `Fin::FeesController` → `Sheet::Fin::Fee`, **nicht** `Sheet::Fin::Fees`.
  Deshalb hat der Beiträge-Bereich ein Kind-Sheet `Sheet::Fin::Fee` mit
  `parent_sheet = Sheet::Fin::Fees`; über den `index`-Sonderfall (§4) rendert
  die Seite dann das Bereichs-Sheet mit dessen Tabs. Bereiche, deren Name schon
  singular ist (`moss`, `bookkeeping`, `controlling`, `sync`), brauchen das nicht.
- Kind-Sheet muss unter `module Sheet; class Fin::Moss < Base; class Fin::MossCardTransaction …`
  verschachtelt liegen (siehe bestehende `sheet/fin/booking.rb` /
  `sheet/fin/bookkeeping.rb`).

## Beteiligte Dateien (Moss-Beispiel)

| Zweck | Datei |
| --- | --- |
| Routes | `config/routes.rb` (`get :moss …`, `resources :moss_transactions …`) |
| Übersicht-Controller | `app/controllers/fin/moss_controller.rb` |
| Transaktionen-Controller | `app/controllers/fin/moss_transactions_controller.rb` |
| Bereichs-Sheet (Tabs + linke Nav) | `app/helpers/sheet/fin/moss.rb` |
| Kind-Sheet (Detailseite) | `app/helpers/sheet/fin/moss_transaction.rb` |
| Linke Unter-Nav | `app/views/fin/_left_nav.html.haml` |
| Views | `app/views/fin/moss/index.html.haml`, `app/views/fin/moss_transactions/{index,show}.html.haml` |
| i18n | `config/locales/wsjrdp_2027.de.yml` (`fin.nav.moss`, `fin.tabs.transactions`, `fin.tabs.moss_all`, `fin.tabs.card_transactions` … für die Unter-Tabs) |
| Hauptnav (oben) | `app/helpers/wsjrdp_2027/navigation_helper.rb` |

## 7. Gruppen-Seite: Tab „Finanzen" mit Unter-Tabs

Die Gruppenseite (`/groups/:id`) trägt neben ihren Core-Tabs den Tab
**Finanzen**; dahinter liegen eigene Unter-Tabs, zunächst nur **Buchhaltung**.

Die Buchhaltung beginnt mit **einer kompakten Zeile**: das gemutete Wort
„Kostenstellen" und in derselben Zeile die **Kostenstellen der Gruppe** als
Chips (Nummer + `display_short_name`), gelesen aus `Group#cost_centers`, also
aus `groups.additional_info["cost_center_numbers"]`. Ein Chip verlinkt die
Kostenstelle nur, wenn `can?(:show, WsjrdpCostCenter)` gilt — eine Unit-Leitung
kommt über ihre eigene Gruppe auf die Seite und hält im Finanzen-Bereich
nichts. Ohne Zuordnung steht dort `groups.finance.bookkeeping.no_cost_centers`.
Zugeordnet werden die Nummern ausschließlich in der Verwaltung (§8).

### Die Kennzahlen-Kacheln

Zwischen der Kostenstellen-Zeile und der Tabelle stehen vier Kacheln im Look
der Kennzahlen-Zeilen auf `/fin` (gemutetes Label, Tabellenziffern), alle als
positive Beträge (die vorzeichenbehafteten Summen mit gedrehtem Vorzeichen):
**Ausgaben Gesamt** (die Buchungen der Gruppe), **Ausgaben Unit-Budget** (der
Teil davon, der gegen das Budget der Unit zählt), **Unit-Budget** (die Summe der
Gesamtbudgets der als Unit-Kostenstelle markierten Kostenstellen der Gruppe)
und **Unit-Budget Verbraucht** (der Anteil in Prozent). Gerechnet wird in
[`Fin::GroupBookkeepingFigures`](../app/domain/fin/group_bookkeeping_figures.rb),
die der Controller als Helper-Methode `bookkeeping_figures` bereitstellt.

Die Kacheln lesen die **gepinnte** Menge — jede Buchung, deren primäre oder
sekundäre Kostenstelle eine der Gruppe ist —, **nicht** das, was der Filter
übrig lässt: die Tabelle beantwortet „was sehe ich gerade an", die Kacheln „wo
steht die Unit". Die gefilterten Zahlen nennt die Summenzeile der Tabelle. Das
Budget ist die Summe der `effective_total_budget` über die Kostenstellen der
Gruppe, die als **Unit-Kostenstelle** markiert sind; ohne ein solches Budget
steht in der Kachel „—" und darunter der Hinweis „kein Unit-Budget
hinterlegt". Die Regel dahinter steht in
[`doc/fin/unit_budget.md`](fin/unit_budget.md).

### Die Buchungstabelle

Unter den Chips stehen die **DATEV-Buchungen der Gruppe**: dieselbe Tabelle wie
auf `/fin/bookkeeping/bookings` (`fin/bookings/_browser` samt Filterzeile,
Builder, Spaltenmenü, Paging, Summenzeile und aufklappbaren Detail-Panes), mit
einer eigenen Policy im `Group::BookkeepingController` (Prefix `gb`). Drei
Deklarationen machen sie zur Gruppen-Tabelle:

- ein **fixer Filter-Slot** `[["any_cost_center", "in", *nummern]]` mit
  `show: :readonly`, aus einem Lambda, das die Kostenstellen der geladenen
  Gruppe liest. Er wird von `state.filter.scope` in die Relation kompiliert und
  als gesperrter Chip angezeigt; keine URL kann ihn entfernen oder aufweiten
  (`doc/wsjrdp/expandable_table.md`, D2e). `any_cost_center` prüft beide
  Kostenstellen-Spalten, eine Buchung erscheint also auch über ihre sekundäre
  Kostenstelle;
- `cols: {only: COLUMNS, default: -> { default_booking_columns }, labels: …}` —
  welche Spalten die Tabelle überhaupt **hat** (Leistungsdatum,
  Primanota-Periode und Sphäre nicht) und dass `booking_date` hier
  „Buchungsdatum" heißt. Die Vorauswahl ist ein **Lambda**, das
  `Wsjrdp::TableStatePolicy#evaluate` pro Request auf dem Controller ausführt:
  das Gegenkonto steht nicht darin (das Konto nennt die Seite, die das Geld
  trägt), und bei **genau einer** Kostenstelle fällt auch die Spalte
  Kostenstelle weg — der gesperrte Chip über der Tabelle nennt sie bereits, und
  jede Zeile würde sie wiederholen. Ab zwei Kostenstellen steht sie wieder da.
  Beide bleiben in `COLUMNS`, das Spaltenmenü bietet sie also weiter an. Ohne
  Gruppe — der Policies-Smoke-Test löst jede Deklaration auf einer
  request-losen Controller-Instanz auf — ist die Liste der Kostenstellen leer
  und die volle Vorauswahl steht;
- `filter: {only: FILTERS, policy: :remember, store_key: …}` — welche Attribute
  der Picker anbietet (ohne Leistungsdatum, Geschäftsjahr, Sphäre,
  Buchungsstapel, Beitragsbuchung), und ein Store-Key je Gruppe
  (`group/bookkeeping:<group_id>`), damit der gemerkte Filter einer Unit nicht
  auf der Seite einer anderen auftaucht.

Eine Spalte hat die Gruppenseite, die `/fin` nur im Spaltenmenü anbietet:
**„Unit-Budget?"** (`unit_budget`, Kürzel `ub`) steht hier gleich hinter dem
Betrag unter den `DEFAULT_COLUMNS`, und das gleichnamige Filter-Attribut steht
in `FILTERS`. Die Zelle sagt `ja` / `nein` und gemutet daneben, woher die
Antwort kommt (`Kostenstelle 9500`, `Konto 66500`, `Buchung`, `Standard`) —
waren sich beide Konten einig, steht dort nichts, das ist der Normalfall.
Gemeint ist jeweils der **aufgelöste** Wert — die Buchung selbst, sonst ihre
Kostenstelle, sonst ihre beiden Konten, sonst der Standard; die Regel steht in
[`doc/fin/unit_budget.md`](fin/unit_budget.md).

Über dem Filter steht dazu eine **Schnellauswahl** mit einem Preset
„Unit-Budget" (`Group::BookkeepingController::PRESETS`): ein Klick setzt den
Benutzer-Slot `unit_budget in (true)`, ein zweiter nimmt ihn wieder weg — ein
Kürzel in den Benutzerteil des Filters, kein Pin, der Slot bleibt als
gewöhnlicher Chip editierbar. Die **Summenzeile** über der Tabelle nennt neben
Anzahl und Summe auch den Unit-Budget-Anteil daran („… · davon Unit-Budget: Y €
(M Buchungen)"); beide Zahlen kommen aus derselben gefilterten Relation, ein
Filter bewegt also beide.

Ein von Hand geschriebenes `?gbc=` / `?gbs=` / `?gbf=` mit einem fremden Token
wird verworfen — `only:` ist dieselbe Durchsetzung wie `exclude:`. Ohne
Kostenstellen gibt es nichts, woran die Tabelle hängen könnte; dann steht nur
der Leer-Hinweis. Der Filter-Builder postet nach
`group_finance_bookkeeping_apply_path` (PRG,
`Wsjrdp::TableStateful#wsjrdp_apply_table_filter`).

### Die Buchungsseite

`detail_page:` und `detail_src:` zeigen auf
`group_finance_bookkeeping_booking_path(group, booking)`: sowohl die
Detailseite einer Zeile als auch das lazy geladene Pane bleiben auf der Route
der Gruppe, es führt nichts nach `/fin`. Die Seite rendert
`Group::BookingsController#show` über `Fin::BookingDetailHost` und die zentrale
Detailansicht `fin/bookings/_detail` — die Gruppenseite gibt nur die Feldliste
vor (`only: FIELDS`), `editable:` und `form_url:` hängen an
`can?(:update_finance, group)`. Was sie zeigt und was eine Unit-Leitung ändern
darf, steht in [`doc/roles.md`](roles.md) → „Finance on a group's page".

**Keinen Zurück-Link**: Lese- wie Bearbeiten-Seite geben `back: nil`
(`doc/fin/detail_partials.md` §9), der Kopf rendert dann keinen Link. Die Seite
wird aus dem Tab Buchhaltung heraus geöffnet, der darüber aktiv stehen bleibt;
ein „Zurück zur Buchhaltung" wäre der Weg, den die Tab-Zeile schon anbietet.
Auf `/fin` steht „Zurück zur Liste" weiter, denn dort ist die Liste eine eigene
Seite und kein Tab.

**Lesen und Bearbeiten sind zwei Seiten.** Die Buchungsseite zeigt die Buchung
(`editing: false`, Detail-Kit §6 in
[`doc/fin/detail_partials.md`](fin/detail_partials.md)); geändert wird auf einer
eigenen Route darunter:

```ruby
get "finance/bookkeeping/bookings/:id/edit" => "group/bookings#edit",
  :as => :edit_finance_bookkeeping_booking
```

Der Helper heißt `group_edit_finance_bookkeeping_booking_path(group, booking)`
(das `:as` wird innerhalb von `resources :groups` mit `group_` präfigiert). Die
Route ist auf `:update_finance` gegattert — die Lesestufe kommt nicht einmal auf
die Seite —, und die Lese-Seite zeigt den Knopf „Bearbeiten" nur dort, wo dieses
Recht gilt. Nach dem Speichern entscheidet der gedrückte Submit: `stay` führt
zurück auf die Bearbeiten-Seite, `save` weiter auf die Lese-Seite
(`Fin::BookingDetailHost#redirect_after_update`, dieselbe Logik wie unter
`/fin`). Das **Pane** in der aufgeklappten Tabellenzeile bleibt davon unberührt:
es behält seinen eigenen Umschalter und postet direkt auf `#update`.

Die Buchung wird ausschließlich innerhalb der Kostenstellen der Gruppe gesucht
(`DatevBooking.where(cost_center_number: …).or(… secondary_cost_center_number …)`
und dann `find`), sonst wäre über die Gruppenroute jede Buchungs-ID des
Kontingents lesbar; eine fremde ID ergibt 404. Der Frame trägt das Prefix der
Tabelle (`wsjrdp_detail_frame("gb", …)`) — ein anderer würde den falschen Frame
beantworten und Turbo zeigte „Content missing".

`Group::BookingsController` deklariert dafür eine eigene, minimale Tabelle
(`wsjrdp_expandable_table_policy prefix: "gb"`, sonst nichts): gebraucht wird
daraus nur die **Verschachtelungstiefe**, und `level` ist das eine Feld, dessen
Param nicht mit dem Prefix genamespaced ist
(`Wsjrdp::TableStatePolicy::SHARED_PARAMS`) — die einbettende Tabelle schreibt
`?expandable_table_level=N` in die Frame-URL, jede Policy liest denselben Wert
zurück.

### Tab in der Gruppen-Sheet-Liste

[`app/helpers/wsjrdp_2027/sheet/group.rb`](../app/helpers/wsjrdp_2027/sheet/group.rb)
patcht `Sheet::Group`. Der Wagon filtert und sortiert die Tabs über die
Whitelist `shown_tabs` — ein Tab braucht daher **beides**: den Eintrag in
`shown_tabs` (Position dort = Position im Menü; `groups.tabs.finance` steht am
Ende) und die Deklaration:

```ruby
tab "groups.tabs.finance",
  :group_finance_bookkeeping_path,
  if: :show_finance
```

`if:` als **Symbol** heißt für den Core `view.can?(:show_finance, group)`
(`Sheet::Tab::Renderer#show?`, §5): Wer die Seite dahinter nicht öffnen darf,
sieht den Tab nicht.

### Die Sheet-Kette

| Sheet | Datei | Rolle |
| --- | --- | --- |
| `Sheet::Group` | Core + Wagon-Patch | Haupt-Tabs der Gruppenseite |
| `Sheet::Group::Finance` | [`app/helpers/sheet/group/finance.rb`](../app/helpers/sheet/group/finance.rb) | Bereichs-Sheet, trägt die Unter-Tabs |
| `Sheet::Group::Bookkeeping` | [`app/helpers/sheet/group/bookkeeping.rb`](../app/helpers/sheet/group/bookkeeping.rb) | Blatt-Sheet der Buchhaltung |
| `Sheet::Group::Booking` | [`app/helpers/sheet/group/booking.rb`](../app/helpers/sheet/group/booking.rb) | Blatt-Sheet einer einzelnen Buchung |

`Sheet::Group::Finance` setzt `parent_sheet = Sheet::Group` und überschreibt
zwei Methoden:

- **`model_name` → `"group"`**: `find_entry` holt den Sheet-Entry als
  `@<model_name>` aus dem View, sonst also `@finance` statt `@group` (§4; der
  Core macht das in `Sheet::Group::Statistic` genauso).
- **`path_args` → `parent_sheet.path_args`**: `Sheet::Base#path_args` eines
  verschachtelten Sheets ist `parent_sheet.path_args + [entry]`. Bei einer
  Person passt das (Gruppe + Person); bei einer Gruppe stünde dieselbe Gruppe
  zweimal darin, und Rails nähme das zweite Argument als **Format** —
  `group_map_path(8, 8)` ergibt `/groups/8/map.8`. Die Finanz-Sheets zeigen die
  Gruppe des Gruppen-Sheets, und die Pfad-Helper nehmen sie genau einmal.

`Sheet::Group::Bookkeeping` erbt von `Sheet::Group::Finance` und ändert nur den
Titel; die `tab`-Zeilen erbt es mit. Auf das Sheet abgebildet wird
`Group::BookkeepingController` über die Namenskonvention aus §4.
`Sheet::Group::Booking` ist dasselbe für `Group::BookingsController`
(Titel „<Gruppe> - Buchung").

**Aktiver Tab auf der Buchungsseite.** Weder der Haupt-Tab Finanzen noch der
Unter-Tab Buchhaltung braucht dafür ein `alt:`: `Sheet::Tab#alt_paths` enthält
immer auch den eigenen `path_method`, und die letzte Runde von
`Wsjrdp2027::Sheet::Base#find_active_tab` matcht diese Pfade als **Präfix**
(`Sheet::Tab::Renderer#alt_path_of?`) — `/groups/8/finance/bookkeeping` ist der
Anfang von `/groups/8/finance/bookkeeping/bookings/5`. Der Info-Tab des Core
trägt `no_alt: true` und schluckt den Treffer nicht, obwohl `/groups/8` Präfix
jedes Gruppenpfads ist. Ein `alt:` mit dem Pfad-Helper der Buchung ginge auch
gar nicht: das Sheet baut die Pfade eines Tabs aus seinen `path_args`, und die
tragen nur die Gruppe, nicht die ID der Buchung — `path_for` liefe in einen
`ActionController::UrlGenerationError`, und zwar auf jeder Gruppenseite.

### Welche Tabs kommen von welchem Sheet?

Das Layout rendert `sheet.render_main_tabs` vom **aktuellen** Sheet, die
Eltern-Sheets über `render_sheets`. Auf `/groups/:id/finance/bookkeeping` heißt
das:

- das Blatt-Sheet (`Sheet::Group::Bookkeeping`) liefert die **Unter-Tabs**, die
  es von `Sheet::Group::Finance` geerbt hat;
- das Eltern-Sheet (`Sheet::Group`) rendert in `render_as_parent` die
  **Haupt-Tabs** der Gruppenseite.

### Action `show`, nicht `index`

`sheet_for_controller` tauscht bei der Action `index` das Controller-Sheet
gegen sein `parent_sheet` (§4). Ein `index` liefe damit unter
`Sheet::Group::Finance` statt unter `Sheet::Group::Bookkeeping` — die
Unter-Tabs fielen weg. Deshalb heißt die Action `show`.

### Berechtigung, Route, i18n

- **Gate:** `Group::BookkeepingController#authorize_action` fragt
  `authorize!(:show_finance, group)`. Alles, was auf diesen Seiten
  **schreibt**, autorisiert zusätzlich `:update_finance`. Wer die beiden
  Rechte hält, steht in [`doc/roles.md`](roles.md) → „Finance on a group's
  page".
- **Route** (`config/routes.rb`, innerhalb `resources :groups do … end`):

  ```ruby
  get "finance/bookkeeping" => "group/bookkeeping#show", as: :finance_bookkeeping
  post "finance/bookkeeping/apply" => "group/bookkeeping#apply",
    as: :finance_bookkeeping_apply
  get "finance/bookkeeping/bookings/:id" => "group/bookings#show",
    as: :finance_bookkeeping_booking
  patch "finance/bookkeeping/bookings/:id" => "group/bookings#update"
  ```

  Das ergibt die Helper `group_finance_bookkeeping_path(group)` für
  `/groups/:group_id/finance/bookkeeping`,
  `group_finance_bookkeeping_apply_path(group)` für das PRG-Ziel des Filters
  und `group_finance_bookkeeping_booking_path(group, booking)` für eine
  Buchung; der PATCH auf denselben Pfad ist das Ziel der Mini-Formulare der
  Detailansicht und braucht keinen eigenen Helper.
- **i18n** (`config/locales/wsjrdp_2027.de.yml`): `groups.tabs.finance` für den
  Haupt-Tab, `groups.finance.tabs.bookkeeping` für den Unter-Tab,
  `groups.finance.bookkeeping.title`, `.cost_centers` und `.no_cost_centers`
  für die Seite selbst.

### Rezept: ein weiterer Unter-Tab

1. Eine `tab`-Zeile in `Sheet::Group::Finance` ergänzen:
   `tab "groups.finance.tabs.<key>", :group_finance_<key>_path, if: :show_finance`.
2. Blatt-Sheet `Sheet::Group::<Key>` anlegen, von `Sheet::Group::Finance`
   abgeleitet, mit eigenem `title`.
3. Controller `Group::<Key>Controller` mit der Action **`show`** und
   `before_action :authorize_action` → `authorize!(:show_finance, group)`.
4. Route `get "finance/<key>" => "group/<key>#show", as: :finance_<key>`
   innerhalb `resources :groups`.
5. i18n-Keys ergänzen.
6. Auf dem „Finanzen"-Tab in `wsjrdp_2027/sheet/group.rb` ein `alt:` mit dem
   neuen Pfad-Helper eintragen, damit der Haupt-Tab auch auf dem neuen
   Unterpfad aktiv bleibt.

### Beteiligte Dateien (Finanzen-Tab)

| Zweck | Datei |
| --- | --- |
| Haupt-Tab + Whitelist | `app/helpers/wsjrdp_2027/sheet/group.rb` |
| Bereichs-Sheet (Unter-Tabs) | `app/helpers/sheet/group/finance.rb` |
| Blatt-Sheets | `app/helpers/sheet/group/bookkeeping.rb`, `app/helpers/sheet/group/booking.rb` |
| Controller | `app/controllers/group/bookkeeping_controller.rb`, `app/controllers/group/bookings_controller.rb` |
| Views | `app/views/group/bookkeeping/show.html.haml`, `app/views/group/bookings/show.html.haml` |
| Routen | `config/routes.rb` (`get "finance/bookkeeping" …` + apply / bookings) |
| i18n | `config/locales/wsjrdp_2027.de.yml` (`groups.tabs.finance`, `groups.finance.*`) |
| Rechte | `app/abilities/wsjrdp_2027/group_ability.rb` |

## 8. Verwaltung (`/fin/admin`)

Der letzte Bereich der linken Unter-Navigation. Er konfiguriert den
Finanzen-Bereich selbst und hat drei Tabs:

| Tab | Pfad | Was er bearbeitet |
| --- | --- | --- |
| Zahlungscodes | `/fin/admin/payment_references` | den Vorrat in `wsjrdp_payment_references` (siehe [`doc/wsjrdp/payment_code.md`](wsjrdp/payment_code.md)) |
| Gruppen-Finanzzugriff | `/fin/admin/finance_groups` | `people.additional_info["finance_group_ids"]` |
| Gruppen-Kostenstellen | `/fin/admin/group_cost_centers` | `groups.additional_info["cost_center_numbers"]` |

Die Seiten Gruppen-Finanzzugriff und Gruppen-Kostenstellen sind die **einzigen** Editoren der beiden Felder; nichts
wird irgendwo abgeleitet oder vorbelegt, und geschrieben wird immer über
`Person#update!` bzw. `Group#update!`, damit die PaperTrail-Version so entsteht,
wie das Modell sie baut.

### Gate

Eine **class-side**-Aktion auf `Group`
([`group_ability.rb`](../app/abilities/wsjrdp_2027/group_ability.rb)):

```ruby
class_side(:configure_finance).if_admin_or_finance_manage
```

`if_admin_or_finance_manage` ist `if_admin || if_finance_manage` — Admin
(`:admin`) oder die Manage-Stufe, und die gilt erst, wenn sie für die Sitzung
gewählt wurde ([`doc/roles.md`](roles.md) → „The finance cap"). Die
Controller von Gruppen-Finanzzugriff und Gruppen-Kostenstellen fragen
`authorize!(:configure_finance, Group)`, und dieselbe Bedingung tragen ihre
Tabs. Die Zahlungscodes sind weiter offen: Lesen und den Kommentar bearbeiten
dürfen die Schreib-Stufe, die Manage-Stufe und Admins (`:show` / `:update` auf
`WsjrdpPaymentReference`, `various_ability.rb`), Codes auf Vorrat erzeugen nur
`:configure_finance`. Der Nav-Eintrag und damit die Karte auf `/fin` (§1)
erscheinen, sobald einer der Tabs sichtbar ist; die Schreib-Stufe sieht den
Bereich also mit dem einen Tab Zahlungscodes. Der Name ist `:configure_finance` und nicht `:admin_finance`, weil
`:admin_finance` auf den Finanz-Modellen allein der Manage-Stufe gehört, hier
aber auch die Admins zugreifen.

### Welche Gruppen, welche Personen

- `Group.finance_configurable` (in
  [`wsjrdp_2027/group.rb`](../app/models/wsjrdp_2027/group.rb)): jede
  `Group::Unit` und `Group::Ist`, deren Name kein „Warteliste" enthält.
- `Person.finance_group_candidates` (in
  [`wsjrdp_2027/person.rb`](../app/models/wsjrdp_2027/person.rb)): Personen mit
  einer **aktiven** Rolle `Group::Root::Leader`, `Group::Unit::Manager` oder
  `Group::Ist::Leader` — nur für sie wirkt `finance_group_ids`. Bestehende
  Einträge anderer Personen stehen trotzdem in der Liste und lassen sich dort
  entfernen.

Die Zugriffs-Liste markiert eine Zeile, deren Rechte die Person **auch ohne den
Eintrag** hält (`Fin::FinanceGroupsHelper#finance_by_role` fragt eine
Ability für eine Kopie der Person mit geleertem `finance_group_ids`).

### tom-select und die Chips-Combobox

Die beiden **Filter-Selects** des Gruppen-Finanzzugriffs benutzen `tom-select`
aus dem **Core** (`app/javascript/javascripts/modules/tom_select.js`). Es wird
allein über die CSS-Klasse aktiviert: jedes Element mit `tom-select` bekommt auf
`turbo:load` und `turbo:render` eine TomSelect-Instanz, ein einfaches `<select>`
also ein durchsuchbares Dropdown. Der Text „keine Einträge" kommt aus
`data-chosen-no-results`. Geschrieben wird das wie im Core als
`class: "form-select tom-select"`; das Element braucht eine `id`.

**Gruppen-Kostenstellen** und das Formular zum Hinzufügen des
Gruppen-Finanzzugriffs benutzen die geteilte **Chips-Combobox** des Wagons
(`shared/wsjrdp/_chips_combobox_styles` und `shared/wsjrdp/_chips_combobox_js`,
dasselbe Widget wie im Filter-Builder —
[`wsjrdp/generic_filter_builder.md`](wsjrdp/generic_filter_builder.md) §2.5).
Auch sie wird allein über ein Attribut aktiviert: jedes
`select[multiple][data-chips-combobox]` bekommt beim Laden und nach jedem
Turbo-Besuch ein Feld aus Chips und Suchfeld. Das `<select>` bleibt versteckt
das Formularfeld und bekommt jede Änderung als `option.selected` und als
`change`-Ereignis. Optionsliste und Tastaturhinweise stehen nur, solange das
Feld den Fokus hat.

### Gruppen-Kostenstellen: eine Seite, ein Formular

Die Seite ist **ein** Formular über alle konfigurierbaren Gruppen. Pro Zeile
steht ein `<select multiple name="cost_center_numbers[<Gruppen-Id>][]">` mit
allen Kostenstellen als Optionen; die gespeicherten Nummern sind ausgewählt und
erscheinen als Chips. Vor jedem Select liegt ein verstecktes Feld mit leerem
Wert — ein geleerter Select schickt sonst nichts, und die leere Liste käme nie
an. Nummern, die noch eine andere Gruppe führt, stehen als kleiner Hinweis
unter dem Select.

Gespeichert wird alles mit **einem** Button am Ende des Formulars. Ober- und
unterhalb der Tabelle steht je ein Hinweis „Änderungen sind noch nicht
gespeichert."; beide tragen `hidden`, bis ein `change`-Ereignis aus dem
Formular kommt — ein kurzer `:javascript`-Block nimmt dann bei beiden das
Attribut weg.

`#update` bekommt `cost_center_numbers` als Hash Gruppen-Id → Nummern-Array,
verwirft die leeren Einträge und prüft erst alles: eine Gruppe außerhalb von
`Group.finance_configurable` oder eine unbekannte Nummer heißt Fehler und
**nichts** wird gespeichert. Danach werden nur die Gruppen geschrieben, deren
Liste sich wirklich unterscheidet (Vergleich der sortierten Listen), jede über
`Group#update!` — eine unveränderte Zeile erzeugt also auch keine Version. Die
Meldung nennt die Zahl der gespeicherten Gruppen oder sagt „Keine Änderungen.".

### Gruppen-Finanzzugriff: ein zweistufiger Editor

Die Seite bearbeitet **erst lokal**. Jede Zeile trägt ihren gespeicherten Stand
in Data-Attributen (`data-person-id`, `data-group-id`, `data-level`,
`data-person-name`, `data-group-name`); ein `:javascript`-Block der View führt
die offene Runde in einer Map `"<Personen-Id>:<Gruppen-Id>"` → Stufe und
zeichnet sie in die Tabelle ein. Geschrieben wird nichts, bis „Anwenden"
gedrückt ist.

Die Stufe ist kein Menü, sondern eine Bootstrap-`btn-group` aus zwei
`<button type="button" data-level>`. Der gespeicherte trägt `active` und
`aria-pressed="true"`; ein Klick auf den anderen merkt eine Stufen-Änderung vor
und zeigt sie als „Anzeigen → Anzeigen + Bearbeiten" daneben, ein Klick zurück
auf den gespeicherten nimmt sie wieder weg. „Entfernen" streicht die Zeile
durch, markiert sie mit „wird entfernt" und bietet „Rückgängig". Eine
gespeicherte Token-Liste, für die die Seite keine Stufe kennt (etwa `update`
allein), steht weiterhin als Rohtext daneben, und keiner der Buttons ist aktiv.

Das Formular zum Hinzufügen nimmt **mehrere** Personen und **mehrere** Gruppen
auf einmal — zwei `select[multiple][data-chips-combobox]` nebeneinander — plus
eine der beiden Stufen als Radio-Paar (`btn-check`, die erste vorausgewählt).
„Hinzufügen" ist ein `type="button"`: es merkt jede Kombination aus Person und
Gruppe vor. Eine Zeile, die die gewählte Stufe schon trägt, bleibt wie sie ist;
eine mit anderer Stufe wird zur Stufen-Änderung; ein neuer Eintrag kommt als
Zeile aus `<template id="finance-group-row-template">` an die Tabelle. Auswahl
und Stufe bleiben stehen, damit die nächste Fuhre von hier aus geht.

Über der Tabelle steht `#finance-groups-pending`: solange nichts offen ist
`hidden`, sonst „%{added} neu, %{changed} geändert, %{removed} entfernt – noch
nicht angewendet" mit „Anwenden" und „Abbrechen". „Abbrechen" verwirft die
ganze Runde und stellt die Zeilen wieder her. „Anwenden" schickt ein
verstecktes Formular (PATCH auf `/fin/admin/finance_groups`) mit dem einen Feld
`changes` — einem JSON-Array aus `{person_id, group_id, level}`, `level` ist
`"show"`, `"show,update"` oder `null` fürs Entfernen.

Solange etwas offen ist, sind die Filter **gesperrt** — ein Filter lädt die
Seite neu und würde die Runde wegwerfen. Gesperrt heißt dasselbe wie bei den
Schnellauswahl-Buttons des Filter-Builders: `aria-disabled="true"`, kein
`href`, `pointer-events: none`, ausgegraut, mit dem Titel „Filter sind gesperrt,
solange Änderungen nicht angewendet sind."; derselbe Satz steht als Hinweis
neben den Filtern.

`#apply` liest `params[:changes]`. Kaputtes JSON oder etwas, das kein Array
ist, heißt Fehler. Danach wird **jede** Änderung geprüft, bevor irgendetwas
geschrieben wird: die Stufe muss eine der beiden sein, für eine Stufe muss die
Gruppe in `Group.finance_configurable` und die Person in
`Person.finance_group_candidates` stehen; fürs Entfernen muss die Person nur
existieren (die Gruppe darf beliebig sein, damit ein veralteter Eintrag
wegkann). Eine einzige unzulässige Änderung lässt die **ganze** Liste
ungespeichert. Dann wird je Person gemischt — Stufen ins gespeicherte Hash,
Entfernungen heraus — und nur die Person geschrieben, deren Hash sich wirklich
unterscheidet, über `Person#update!`: eine Version je Person. Gezählt wird
gegen den **gespeicherten** Stand, eine Änderung auf die schon gesetzte Stufe
zählt also nichts. Die Meldung nennt die drei Zahlen oder sagt „Keine
Änderungen.".

Vor den beiden bestehenden Filtern steht der **Bereichs-Filter**: eine
`btn-group` aus Links mit dem GET-Parameter `family`, die die übrigen
Filter-Parameter mitnehmen. Die Einträge leiten sich aus
`Group.finance_configurable` ab — „Alle", je eine Unit-Familie (der
Anfangsbuchstabe eines Namens nach `/\A([A-Z])\d+\z/`, Parameter `unit:A`),
„Sonstige Units" (`unit:other`, jede andere Unit) und „IST-Gruppen" (`ist`).
Der aktive Eintrag trägt `active`. Der Filter grenzt die Zeilen ein und wirkt
mit Gruppen- und Personen-Filter zusammen.

### Sheets und Routen

Der Bereich hat keine eigene Seite: `/fin/admin` rendert den ersten Tab, die
Zahlungscodes.
Bereichs-Sheet ist `Sheet::Fin::Admin`, die drei Controller-Sheets sind —
singularisiert (§6) — `Sheet::Fin::FinanceGroup`,
`Sheet::Fin::GroupCostCenter` und `Sheet::Fin::PaymentReference`, alle mit
`parent_sheet = Sheet::Fin::Admin` und `always_render_parent`.

**Fallstrick:** In den Sheets liegt alles unter `module Sheet`, und dort löst
das nackte `Group` auf `Sheet::Group` auf. Die Tab-Bedingungen schreiben
deshalb `::Group`.

Die Seite eines Zahlungscodes (`/fin/admin/payment_references/:id`, Action
`show`) läuft unter `Sheet::Fin::PaymentReference` — keine `index`-Action,
also kein Tausch gegen das Eltern-Sheet (§4); `always_render_parent` zeigt die
drei Tabs trotzdem. Der Tab „Zahlungscodes" bleibt aktiv, weil sein Pfad
Präfix des Code-Pfads ist (§7, „Aktiver Tab auf der Buchungsseite"). Die
Zahlungscodes-Liste ist eine `expandable_table`; Spalten, Filter und Seite
eines Codes beschreibt [`doc/wsjrdp/payment_code.md`](wsjrdp/payment_code.md)
→ „The Zahlungscodes page".

### Beteiligte Dateien (Verwaltung)

| Zweck | Datei |
| --- | --- |
| Bereichs-Sheet (Tabs + linke Nav) | `app/helpers/sheet/fin/admin.rb` |
| Kind-Sheets | `app/helpers/sheet/fin/finance_group.rb`, `app/helpers/sheet/fin/group_cost_center.rb`, `app/helpers/sheet/fin/payment_reference.rb` |
| Controller | `app/controllers/fin/finance_groups_controller.rb`, `app/controllers/fin/group_cost_centers_controller.rb`, `app/controllers/fin/payment_references_controller.rb` |
| Helper | `app/helpers/fin/finance_groups_helper.rb`, `app/helpers/fin/payment_references_helper.rb` |
| Zahlungscodes-Tabelle (Spalten, Filter) | `app/domain/fin/payment_references_columns.rb`, `app/domain/fin/payment_references_filter_schema.rb` |
| Views | `app/views/fin/finance_groups/index.html.haml`, `app/views/fin/group_cost_centers/index.html.haml`, `app/views/fin/payment_references/{index,show,_detail}.html.haml` |
| Chips-Combobox | `app/views/shared/wsjrdp/_chips_combobox_styles.html.haml`, `app/views/shared/wsjrdp/_chips_combobox_js.html.haml` |
| Routen | `config/routes.rb` (`get :admin …`, `scope "admin" do … end`) |
| Linke Unter-Nav | `app/views/fin/_left_nav.html.haml` |
| Karte auf `/fin` | `app/helpers/fin/overview_helper.rb` (`AREAS`, `#fin_areas`) |
| i18n | `config/locales/wsjrdp_2027.de.yml` (`fin.nav.admin`, `fin.tabs.finance_groups`, `fin.tabs.group_cost_centers`, `fin.tabs.payment_references`, `fin.finance_groups.*`, `fin.group_cost_centers.*`, `fin.payment_references.*`, `fin.areas.admin.purpose`) |
| Rechte | `app/abilities/wsjrdp_2027/group_ability.rb` |

Die Routen-Helfer: `fin_admin_path`, `fin_admin_finance_groups_path` (GET) und
`fin_admin_apply_finance_groups_path` (PATCH, derselbe Pfad) sowie
`fin_admin_group_cost_centers_path` — letzterer für GET und als PATCH-Ziel
`fin_admin_save_group_cost_centers_path`. Beide Seiten schicken **eine**
Änderungsliste über alle Zeilen, deshalb ist der Schreib-Pfad je Seite eine
**Collection-Route**. Die Zahlungscodes haben `fin_admin_payment_references_path`
(GET), `fin_admin_generate_payment_references_path` (POST, derselbe Pfad),
`fin_admin_apply_payment_references_path` (POST `…/apply`, das PRG-Ziel des
Filter-Builders) und als einzige Member-Route des Bereichs
`fin_admin_payment_reference_path` (GET `…/:id`, nur Ziffern) für die Seite
eines Codes.

## 9. Dokumente (Hauptpunkt) und Dokumentenverwaltung (Einstellungen)

Beides nur für Admins (`:manage_documents` auf `WsjrdpDocument`,
`Wsjrdp2027::Ability#define_document_abilities`).

- **Hauptpunkt Dokumente** zwischen Finanzen und Kontingent
  (`Wsjrdp2027::NavigationHelper::WSJRDP_MAIN_DOCUMENTS`): führt auf
  `/documents` und ist für `documents` und
  `document_management/document_kinds` aktiv, nicht für
  `registration_documents`. Bereichs-Sheet `Sheet::Documents`, ohne linke
  Unter-Navigation; seine Tabs sind die einzige Navigation.
- **Einstellungen → Dokumentenverwaltung**: der Eintrag kommt über den
  Core-Hook `render_extensions(:admin_nav_main)`
  (`shared/_admin_nav_main_wsjrdp_2027`); `Wsjrdp2027::NavigationHelper`
  ergänzt `active_for` des Hauptpunkts Einstellungen um
  `document_management` und `inactive_for` um `document_kinds`.
  Bereichs-Sheet `Sheet::DocumentManagement` (erbt von `Sheet::Admin`, also
  mit der linken Navigation der Einstellungen).

| Bereich | Tab | URL | Controller | Sheet |
|---|---|---|---|---|
| Einstellungen | Übersicht | `/document_management` | `DocumentManagementController` | `Sheet::DocumentManagement` |
| Einstellungen | Anmelde-Dokumente | `/document_management/registration_documents` | `DocumentManagement::RegistrationDocumentsController` | `Sheet::DocumentManagement::RegistrationDocument` |
| Dokumente | Alle | `/documents`, Detail `/documents/:id/details` | `DocumentManagement::DocumentsController` | `Sheet::DocumentManagement::Document` |
| Dokumente | Nach Person und Art | `/documents/by_person_and_kind`, Detail `/documents/by_person_and_kind/:id` | `DocumentManagement::DocumentGroupsController` | `Sheet::DocumentManagement::DocumentGroup` |
| Dokumente | Arten | `/document_management/document_kinds`, Seite/Formular `/document_management/document_kinds/:id`, `new` | `DocumentManagement::DocumentKindsController` | `Sheet::DocumentManagement::DocumentKind` |

Die Tab-Sheets hängen wie bei den Zahlungscodes mit `parent_sheet` und
`always_render_parent` an ihrem Bereichs-Sheet: Anmelde-Dokumente erbt von
`Sheet::Admin`, die Tabs des Hauptpunkts erben von
`Sheet::DocumentManagement::DocumentsTab` (ohne linke Navigation,
`left_nav?` false). `/documents/:id` bleibt der
Download der Datei (`Wsjrdp::DocumentsController`), die Detailseite ist
`/documents/:id/details`. Was die Tabs Anmelde-Dokumente und Dokument-Arten
tun, steht in `doc/wsjrdp/documents.md`, Abschnitte „Registration documents“
und „Document management“.
