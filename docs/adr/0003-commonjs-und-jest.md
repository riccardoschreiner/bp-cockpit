# ADR-0003: CommonJS und Jest für Handler und Tests

- **Status:** akzeptiert
- **Datum:** 2026-11-27

## Kontext
`cds init` (CAP 10) legt Projekte als ES-Module an (`"type": "module"`). Gefordert sind Tests mit `cds.test` und Jest. Jest unterstützt ES-Module nur über einen experimentellen Node-Schalter.

## Entscheidung
Das Projekt läuft als **CommonJS** (kein `"type": "module"` in `package.json`); Tests mit **Jest** und `@cap-js/cds-test`. Die ESLint-Konfiguration bleibt `eslint.config.mjs` (Dateiendung erzwingt ESM nur für diese Datei).

## Konsequenzen
- Keine experimentellen Node-Schalter in CI und lokal.
- Ein späterer Wechsel auf ESM ist möglich (dann z. B. `node --test` statt Jest) und betrifft nur Handler- und Testdateien.
