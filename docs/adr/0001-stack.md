# ADR-0001: Technologie-Stack

- **Status:** vorgeschlagen (abzugleichen mit dem Stack des Artikel-Cockpits)
- **Datum:** 2026-11-27

## Kontext
Das BP-Cockpit soll auf SAP BTP laufen und den Stack des bestehenden Artikel-Cockpits wiederverwenden. Dessen Stack ist zum Zeitpunkt dieser Entscheidung nicht bekannt. S/4 läuft On-Premise.

## Entscheidung
- **SAP CAP, Node.js** (`@sap/cds` 10) als Backend — SAPs empfohlenes Programmiermodell auf BTP; Draft, OData V4, Fiori-Annotationen und Mocking externer Services sind eingebaut.
- **Persistenz:** SQLite lokal und in Tests, **HANA Cloud** in BTP (ab Phase 2).
- **Laufzeit:** BTP Cloud Foundry, Deployment über `mta.yaml` (ab Phase 2).
- **UI:** Fiori Elements V4 (List Report + Object Page) mit Draft; Eigenentwicklung nur bei echtem Bedarf.
- **S/4-Anbindung:** BTP Destination mit Proxy-Typ On-Premise über den **Cloud Connector**.
- **Authentifizierung:** XSUAA mit den Rollen Requester, Maintainer, Approver, Admin (ab Phase 2; lokal Mock-Benutzer).

## Konsequenzen
- Lokale Entwicklung braucht kein S/4 und kein BTP-Konto.
- Weicht das Artikel-Cockpit ab (z. B. CAP Java, IAS statt XSUAA, anderer Approuter), wird diese ADR überarbeitet, bevor Phase 2 (Deployment) beginnt — bis dahin ist der Wechsel billig.
