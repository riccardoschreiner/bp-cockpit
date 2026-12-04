# ADR-0005: Änderungshistorie mit @cap-js/change-tracking

- **Status:** akzeptiert
- **Datum:** 2026-12-04

## Kontext
Je Pflegeantrag soll auf Feldebene nachvollziehbar sein, wer wann welchen Wert von alt auf neu geändert hat — auch in den Teilbereichen (Adresse, Bank, Steuer, Buchungskreis, Einkaufsorganisation).

## Entscheidung
Wir verwenden das offizielle CAP-Plugin **`@cap-js/change-tracking`** (Version 2) statt einer eigenen Historientabelle. Getrackte Felder werden in `db/change-tracking.cds` mit `@changelog` annotiert.

## Konsequenzen
- Erfasst wird über **Datenbank-Trigger** (SQLite lokal, HANA Cloud produktiv). Damit ist jede Änderung protokolliert, egal über welchen Weg sie in die Tabelle kommt — auch über künftige Actions oder Hintergrundjobs.
- Das Plugin liefert eine fertige Ansicht (`changes`) samt Abschnitt „Änderungshistorie“ auf der Object Page.
- **Neue Felder müssen ausdrücklich `@changelog` bekommen**; ohne Annotation fehlen sie still in der Historie.
- **Felder mit `@PersonalData` protokolliert das Plugin bewusst nicht** (sonst wäre das Protokoll ein Weg am Audit-Logging vorbei). Werden später personenbezogene Felder (z. B. bei natürlichen Personen) so annotiert, braucht es für sie Audit-Logging statt Änderungshistorie. Das ist mit dem Datenschutz abzustimmen, bevor produktive Daten im Cockpit liegen.
- Ein Versionswechsel des Plugins kann ein Schemaupdate der Protokolltabelle mit sich bringen (so beim Wechsel auf Version 2); Updates daher bewusst und mit Blick in die Migrationshinweise.
