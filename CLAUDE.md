# CLAUDE.md

Projektkonventionen und Architekturentscheidungen des BP-Cockpits — für Menschen und für Claude Code. Diese Datei wird mit jeder Phase fortgeschrieben; Begründungen größerer Entscheidungen stehen als ADR unter [`docs/adr/`](./docs/adr/).

## Zweck

Business Partner werden **nicht** direkt in S/4 (Transaktion `BP`) angelegt oder geändert, sondern als **Pflegeantrag** im Cockpit erfasst, geprüft und nach dem 4-Augen-Prinzip freigegeben. Erst nach der Freigabe wird nach S/4 verbucht. Das Cockpit hält bis dahin nur Staging-Daten; Stammdatenführendes System bleibt S/4.

## Rahmenbedingungen (Stand Phase 1)

| Thema | Festlegung | Quelle |
|---|---|---|
| S/4-Variante | On-Premise → Zugriff über BTP Destination + Cloud Connector | Fachentscheidung |
| MDG | nicht im Einsatz | Fachentscheidung |
| Datenqualität heute | SDQC (Retail Solutions): SAP-Add-on, führt DQ-Regeln **in S/4** aus — siehe Abschnitt „Datenqualität und SDQC" | Fachentscheidung |
| Scope Release 1 | BP-Rolle **Lieferant** mit allgemeinen Daten, Adressen, Bank, Steuer, **Buchungskreisdaten** (z. B. Abstimmkonto, Zahlungsbedingungen) und **Einkaufsorganisationsdaten** | Fachentscheidung |
| Nummernvergabe | **intern in S/4** → BP-Nummer existiert erst nach dem Verbuchen | Fachentscheidung |
| Schreibweg nach S/4 | `API_BUSINESS_PARTNER`, hinter einem Adapter gekapselt | [ADR-0002](./docs/adr/0002-schreibweg-s4.md) |
| Stack | CAP Node.js, SQLite lokal, HANA Cloud, BTP Cloud Foundry, Fiori Elements V4 | [ADR-0001](./docs/adr/0001-stack.md) |
| Änderungshistorie | `@cap-js/change-tracking` (Datenbank-Trigger) | [ADR-0005](./docs/adr/0005-aenderungshistorie.md) |
| S/4-Metadaten | On-Prem-EDMX aus SAP-samples, bis das eigene `$metadata` vorliegt | [ADR-0004](./docs/adr/0004-metadatenquelle.md) |

## Ordnerstruktur (CAP-Standard)

```
db/          CDS-Domänenmodell (Pflegeantrag, Staging-Daten) und Testdaten (db/data/*.csv)
srv/         Service-Definitionen (*.cds) und Handler (*.js)
srv/external/  Importierte S/4-Metadaten (EDMX → CSN via `cds import`) — nie von Hand ändern
app/         Fiori-Elements-Apps (je App ein Ordner mit annotations.cds und webapp/)
test/        Jest-Tests mit cds.test
docs/adr/    Architecture Decision Records
```

Konfiguration steht in `package.json` unter `cds` (profilabhängig: `[development]`, `[test]`, später `[production]`). `.cdsrc-private.json` (lokale Zugangsdaten) ist in `.gitignore` und wird nie committet.

## Konventionen

- **Keine erfundenen SAP-Felder oder -Entitäten.** Was die S/4-Schnittstelle betrifft, kommt ausschließlich aus den offiziellen Metadaten (`$metadata` von `API_BUSINESS_PARTNER`, importiert mit `cds import`). Ein Feldname, der nicht in der EDMX steht, wird nicht verwendet — auch nicht im Mock. Bevorzugte Quelle ist die `$metadata` des **eigenen** S/4-Systems, weil sie genau dessen Release entspricht; der SAP Business Accelerator Hub ist die Alternative.
- **Das Cockpit-Datenmodell ist nicht die API.** Staging-Entitäten haben eigene, sprechende Namen; die Abbildung auf die API-Felder liegt an genau einer Stelle (Adapter, ab Phase 1d). Grund: Die API ändert sich mit dem S/4-Release, das Antragsmodell soll das nicht.
- **Antrags-ID ≠ BP-Nummer.** Wegen interner Nummernvergabe hat ein Anlageantrag bis zum Verbuchen keine BP-Nummer. Der Antrag trägt eine eigene ID; die BP-Nummer wird nach erfolgreichem Verbuchen zurückgeschrieben. Dublettenprüfung darf sich daher nie auf die BP-Nummer stützen.
- **Statusübergänge an genau einer Stelle.** Erlaubte Übergänge (Entwurf → eingereicht → in Prüfung → freigegeben/abgelehnt → verbucht/fehlerhaft) werden zentral definiert und in den Actions geprüft, nicht in jeder Action einzeln nachgebaut.
- **4-Augen-Prinzip serverseitig.** „Anforderer ≠ Freigeber" wird in der Action `approve` geprüft, nicht nur über Rollen — ein Benutzer kann Requester **und** Approver sein.
- **CommonJS + Jest** (siehe [ADR-0003](./docs/adr/0003-commonjs-und-jest.md)). Tests laufen gegen SQLite im Speicher; `test/config.test.js` sichert das ab. Tests, die S/4 brauchen, starten mit `cds.test('serve', 'all', '--with-mocks', '--in-memory')`.
- **Jede neue Test-Zusicherung muss ohne den Fix rot werden** — einmal mit absichtlich eingebautem Fehler ausprobieren, bevor sie als Absicherung gilt.

## Datenmodell (Phase 1c)

- **Ein Pflegeantrag = ein Lieferant** (`db/schema.cds`, `ChangeRequests`). Kopf mit Antragsart (`CREATE`/`CHANGE`), Status, Begründung, Workflow-Feldern; die Lieferantendaten hängen als Kompositionen daran: `general` (genau einer), `addresses`, `bankAccounts`, `taxNumbers`, `roles`, `companyCodes`, `purchasingOrgs`. Dazu `postingMessages` für die Antworten aus S/4.
- **Feldlängen folgen der EDMX** (z. B. Name 1 = 40, IBAN = 34). Ein zu langer Wert wird schon beim Erfassen abgewiesen, nicht erst beim Verbuchen abgeschnitten — `test/datamodel.test.js` prüft das.
- **Statuswerte sind eine Code-Liste** (`RequestStatus`, Daten in `db/data/`), mit `criticality` für die Einfärbung und `isFinal` für Endzustände. Endzustände sind nur `REJECTED` und `POSTED`; `FAILED` ist bewusst **kein** Endzustand, weil ein an S/4 gescheiterter Antrag nach Korrektur erneut verbucht werden soll. Die erlaubten Übergänge selbst folgen in Phase 1d.
- **Workflow- und S/4-Felder sind im Service `@readonly`** (Status, Anforderer, Freigeber, BP-Nummer, S/4-Stand, Zeitstempel). Setzen dürfen sie nur die Actions bzw. das Vorbelegen; ein Client, der `status_code: 'POSTED'` mitschickt, wird ignoriert — Test vorhanden.
- **`s4Snapshot`** hält beim Änderungsantrag den S/4-Stand zum Zeitpunkt des Vorbelegens (JSON). Er ist die Grundlage für die Alt/Neu-Anzeige gegenüber S/4 und für die spätere Konfliktprüfung vor `post`. Das ist etwas anderes als die Änderungshistorie: der Snapshot sagt, *was gegenüber S/4 anders ist*, die Historie, *wer im Antrag was wann geändert hat*.
- **Änderungshistorie über `@cap-js/change-tracking`** ([ADR-0005](./docs/adr/0005-aenderungshistorie.md)), Annotationen in `db/change-tracking.cds`. Das Plugin arbeitet mit Datenbank-Triggern (SQLite und HANA). Änderungen an Teilbereichen (z. B. IBAN) hängen als `children` am Eintrag des Antrags. **Neues Feld = auch dort `@changelog` ergänzen**, sonst fehlt es in der Historie, ohne dass etwas auffällt.
- **Bezeichnungen** stehen in `_i18n/i18n.properties` (Deutsch) und werden in `db/labels.cds` zugeordnet — dort und nicht erst in der App, weil die Änderungshistorie sie ebenfalls anzeigt.
- **Länder, Sprachen, Währungen** kommen aus `@sap/cds-common-content` (ISO-Codes mit Texten) — keine eigenen Listen.
- **Beispielanträge** in `db/data/` (BPA-000001 bis -000004: Entwurf, eingereicht, freigegeben, abgelehnt als Dublette). Benutzer `alice` (Anforderin) und `bob` (Freigeber) sind CAP-Mock-Benutzer; Rollen dazu kommen in Phase 1d.

## S/4-Mock und Metadaten

- **Metadaten:** `srv/external/API_BUSINESS_PARTNER.edmx` ist die **On-Premise-Fassung** (`OP_API_BUSINESS_PARTNER_SRV`) aus SAPs öffentlichem Repository `SAP-samples/cloud-sdk-js` (Stand des Commits vom 2026-04-01), importiert mit `cds import --as cds`. Welchem S/4-Release sie entspricht, steht nicht in der Datei. Sobald Zugriff auf das eigene System besteht, wird sie durch dessen `$metadata` ersetzt und neu importiert ([ADR-0004](./docs/adr/0004-metadatenquelle.md)).
- **Mock:** Ohne Zugangsdaten bedient CAP den Service selbst (`cds watch` = `cds serve all --with-mocks`), unter `/odata/v4/api-business-partner`. Die Daten kommen aus `srv/external/data/API_BUSINESS_PARTNER-*.csv` und werden vom Skript nicht erzeugt, sondern liegen als Dateien im Repo.
- **Testdaten sind fiktiv, aber formal gültig:** IBAN- und USt-IdNr.-Prüfziffern stimmen, Banknamen heißen „Beispielbank …“, SWIFT-Codes beginnen mit `BSPL`. Bewusst enthalten: Dublette über Anschrift (1000101/1000102, Name in Umschrift), Dublette über USt-IdNr. (1000103/1000104), gesperrter Lieferant (1000107), natürliche Person (1000108), Altbestand ohne Bank und USt-IdNr. (1000111), ausländische Lieferanten (AT, NL).
- **Customizing-Werte im Mock sind Platzhalter** (Buchungskreise 1010/1020, Einkaufsorganisationen 1010/1020, Abstimmkonto 21100000, Zahlungsbedingung 0001, Gruppierung 0001, Rollen FLVN00/FLVN01, Steuertypen DE0/AT0/NL0). Sie folgen gängigen SAP-Standardwerten, sind aber gegen das eigene System abzugleichen, bevor eine Prüfung im Cockpit auf sie baut.
- **Kein `$expand` über die S/4-Navigationen.** Die V2-Metadaten enthalten keine Fremdschlüssel-Angaben; der Mock verweigert deshalb `to_Supplier` & Co. („has no foreign keys“). Gelesen wird je Teilentität mit Filter auf `BusinessPartner`/`Supplier` — das funktioniert gegen Mock und echtes System gleich, und es gibt nur einen Lesepfad.
- **Jede CSV-Spalte muss in der EDMX stehen** — `test/s4-mock.test.js` prüft das, weil der Mock unbekannte Spalten sonst still schluckt.
- **Lokal läuft SQLite im Speicher** (`[development]` und `[test]`): Jeder Neustart von `cds watch` lädt die Testdaten frisch. Anträge, die man im UI anlegt, überleben einen Neustart deshalb nicht — bewusst, solange sich das Modell noch ändert.

## Typische Kommandos

```bash
npm run watch     # cds watch auf http://localhost:4004
npm test          # Jest + cds.test
npm run lint      # ESLint inkl. @sap/eslint-plugin-cds
npm run verify    # lint + test — vor jedem Commit
```

## Datenqualität und SDQC

SDQC ist ein SAP-Add-on eines Drittanbieters, das DQ-Regeln **in S/4** ausführt. Eine Regel kann bei der Pflege als Info erscheinen, das Speichern verhindern oder an Schnittstellen laufen. Aufgebaut wurde es für Artikeldaten; für Business Partner gibt es erste Regeln.

Folgen für das Cockpit:

- **S/4 bleibt die letzte Prüfinstanz.** Die Prüfungen im Cockpit (Pflichtfelder, USt-ID formal, Dubletten) sind **Vorprüfungen**, damit ein Antrag nicht erst nach der Freigabe scheitert. Sie ersetzen SDQC nicht und bilden dessen Regeln nicht nach — zwei Regelwerke für dieselbe Sache laufen auseinander.
- **`post` muss Ablehnungen aus S/4 vollständig zurückmelden.** Lehnt S/4 (oder eine SDQC-Regel an der Schnittstelle) das Speichern ab, wird der Antrag `fehlerhaft`, und die Meldungstexte aus der Antwort werden am Antrag gespeichert und angezeigt — nicht nur „Fehler beim Verbuchen".
- **Ob SDQC-Regeln beim Schreiben über `API_BUSINESS_PARTNER` greifen, ist je Regel zu prüfen** — das hängt davon ab, wie die Regel in SDQC eingehängt ist. Im Mock wird deshalb eine S/4-Ablehnung mit Meldungstext simulierbar sein, damit dieser Pfad ohne S/4 testbar ist.
- **Später denkbar:** SDQC-Regeln schon vor der Freigabe aus dem Cockpit aufrufen. Ob SDQC dafür eine Schnittstelle bietet, ist unbekannt und wird nicht angenommen.

## Offene Punkte

- **SDQC-Regeln für BP:** Welche Regeln gibt es, welche verhindern das Speichern, und laufen sie bei Anlage/Änderung über `API_BUSINESS_PARTNER`?
- **Identität in S/4:** technischer Benutzer oder Principal Propagation (wer steht in S/4 als Ändernder)?
- **Parallelpflege in S/4:** Wird weiterhin direkt in S/4 gepflegt? Dann braucht `post` eine Konfliktprüfung gegen den beim Vorbelegen gelesenen Stand.
- **Artikel-Cockpit:** Stack unbekannt; Annahmen in ADR-0001 sind abzugleichen, sobald Zugriff besteht.
