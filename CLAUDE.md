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
- **CommonJS + Jest** (siehe [ADR-0003](./docs/adr/0003-commonjs-und-jest.md)). Tests laufen gegen SQLite im Speicher; `test/config.test.js` sichert das ab.
- **Jede neue Test-Zusicherung muss ohne den Fix rot werden** — einmal mit absichtlich eingebautem Fehler ausprobieren, bevor sie als Absicherung gilt.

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
