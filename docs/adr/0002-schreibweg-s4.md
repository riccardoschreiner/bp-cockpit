# ADR-0002: Schreibweg nach S/4 — API_BUSINESS_PARTNER statt MDG Change Request

- **Status:** akzeptiert
- **Datum:** 2026-11-27

## Kontext
Nach der Freigabe muss ein Pflegeantrag nach S/4 verbucht werden. Zur Wahl standen das Schreiben über die Standard-API `API_BUSINESS_PARTNER` (OData V2) und das Anlegen eines MDG Change Requests. MDG ist nicht im Einsatz. Im Einsatz ist SDQC (Retail Solutions) zur Datenqualität.

## Entscheidung
Verbucht wird über **`API_BUSINESS_PARTNER`**. Der Schreibzugriff liegt hinter einem **Adapter** im Cockpit, sodass ein späterer Wechsel auf MDG (falls es eingeführt wird) nur den Adapter betrifft, nicht Statusmodell, Datenmodell oder UI.

## Konsequenzen
- Die fachliche Freigabe liegt allein im Cockpit — ein Workflow, nicht zwei.
- Validierungen, die S/4 nur in eigenen Oberflächen ausführt, greifen beim API-Aufruf nicht zwingend. SDQC-Regeln können laut Fachbereich auch an Schnittstellen laufen und das Speichern verhindern; **welche BP-Regeln beim API-Aufruf greifen, ist je Regel zu prüfen** (siehe CLAUDE.md, „Datenqualität und SDQC“). Das Cockpit prüft deshalb vor, ersetzt SDQC nicht und muss jede Ablehnung aus S/4 mit Meldungstext am Antrag festhalten.
- Eine Änderung über mehrere Teilentitäten (Adresse, Bank, Steuer, Rolle) besteht aus mehreren Aufrufen. Ob diese in S/4 gemeinsam oder einzeln verbucht werden, ist für das konkrete System zu prüfen. Bis dahin gilt: Das Statusmodell kennt **„fehlerhaft"** auch für teilweise verbuchte Anträge, und der Antrag protokolliert, welcher Teil verbucht wurde.
- Wegen interner Nummernvergabe liefert erst die Anlage-Antwort die BP-Nummer; sie wird in den Antrag zurückgeschrieben.
