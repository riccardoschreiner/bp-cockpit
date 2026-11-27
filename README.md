# BP-Cockpit

Fiori-Oberfläche auf SAP BTP zur Pflege von Business Partnern (Release 1: Lieferanten), entkoppelt von den S/4-Standardtransaktionen: Pflegeantrag anlegen → prüfen → freigeben (4-Augen-Prinzip) → erst danach nach S/4 verbuchen.

Stack: SAP CAP (Node.js), SQLite lokal, HANA Cloud auf BTP Cloud Foundry, Fiori Elements.

Architektur, Konventionen und Entscheidungen: [`CLAUDE.md`](./CLAUDE.md) und [`docs/adr/`](./docs/adr/).

## Lokal starten

```bash
npm install
npm run watch      # cds watch, http://localhost:4004
npm test           # Jest + cds.test
npm run lint       # ESLint inkl. CDS-Regeln
```
