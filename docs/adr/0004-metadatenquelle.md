# ADR-0004: Quelle der S/4-Metadaten für API_BUSINESS_PARTNER

- **Status:** akzeptiert (vorläufig, bis das eigene `$metadata` vorliegt)
- **Datum:** 2026-12-04

## Kontext
Mock und spätere Anbindung sollen nur Felder verwenden, die in den offiziellen Metadaten stehen. Das eigene S/4 (On-Premise) ist aus der Entwicklungsumgebung nicht erreichbar; der SAP Business Accelerator Hub verlangt ein Login und ist aus der Entwicklungsumgebung gesperrt.

## Entscheidung
Verwendet wird `OP_API_BUSINESS_PARTNER_SRV.edmx` aus SAPs öffentlichem Repository `SAP-samples/cloud-sdk-js` (`samples/cf-sample-application/resources/service-specs/`, Commit `45804ef`, 2026-04-01) — die **On-Premise**-Fassung. Die daneben liegende Cloud-Fassung enthält sieben zusätzliche Entitäten (adressabhängige Kunden- und Steuerdaten), die für Lieferanten in Release 1 nicht gebraucht werden. Abgelegt als `srv/external/API_BUSINESS_PARTNER.edmx`, importiert mit `cds import --as cds`.

## Konsequenzen
- Alle für Release 1 nötigen Entitäten sind enthalten: `A_BusinessPartner`, `A_BusinessPartnerAddress`, `A_BusinessPartnerBank`, `A_BusinessPartnerTaxNumber`, `A_BusinessPartnerRole`, `A_Supplier`, `A_SupplierCompany`, `A_SupplierPurchasingOrg`.
- Das S/4-Release der Datei ist unbekannt. Einzelne Felder können im eigenen System fehlen oder hinzukommen.
- **Ablösung:** Sobald Zugriff besteht, `https://<s4-host>/sap/opu/odata/sap/API_BUSINESS_PARTNER/$metadata` speichern, die Datei ersetzen, `cds import` erneut ausführen und `npm test` laufen lassen — der Test „jede CSV-Spalte existiert in den offiziellen Metadaten“ zeigt dann, ob Testdaten Felder verwenden, die das eigene System nicht kennt.
