// Domänenmodell des BP-Cockpits.
// Pflegeanträge und ihre Staging-Daten leben hier, NICHT in S/4. Erst `post` (Phase 1d) überträgt sie.
// Feldnamen sind bewusst sprechend und unabhängig von API_BUSINESS_PARTNER; Längen folgen der EDMX,
// damit nichts erfasst werden kann, was S/4 beim Verbuchen abschneiden oder ablehnen müsste.
// Die Abbildung Feld → API-Feld steht an genau einer Stelle: im Adapter (Phase 1d).
namespace bp.cockpit;

using {
  cuid,
  managed,
  sap.common.CodeList,
  Country,
  Currency,
  Language,
} from '@sap/cds/common';

// ---------------------------------------------------------------------------
// Code-Listen des Antrags
// ---------------------------------------------------------------------------

/** Anlage eines neuen Lieferanten oder Änderung eines bestehenden. */
entity RequestTypes : CodeList {
  key code : String(10); // CREATE | CHANGE
}

/**
 * Lebenszyklus eines Pflegeantrags. Welche Übergänge erlaubt sind, steht an genau einer Stelle (Phase 1d).
 * criticality steuert die Einfärbung in Fiori (0 neutral, 1 rot, 2 gelb, 3 grün, 5 blau) —
 * zusätzlich zum Text, nie statt seiner.
 */
entity RequestStatus : CodeList {
  key code        : String(12); // NEW | SUBMITTED | IN_REVIEW | APPROVED | REJECTED | POSTED | FAILED
      criticality : Integer;
      isFinal     : Boolean default false; // Endzustand: keine Aktion mehr möglich
}

/** Kategorie des Geschäftspartners — Werte wie in S/4 (A_BusinessPartner.BusinessPartnerCategory). */
entity PartnerCategories : CodeList {
  key code : String(1); // 1 Person, 2 Organisation
}

// ---------------------------------------------------------------------------
// Pflegeantrag
// ---------------------------------------------------------------------------

/**
 * Ein Pflegeantrag = ein Lieferant, angelegt oder geändert.
 * Die ID ist eine UUID; requestNumber ist die lesbare Nummer für Menschen (vergeben beim Anlegen, Phase 1d).
 * Die BP-Nummer existiert bei Anlage erst nach dem Verbuchen (interne Nummernvergabe in S/4).
 */
entity ChangeRequests : cuid, managed {
  requestNumber      : String(12);
  requestType        : Association to RequestTypes not null;
  status             : Association to RequestStatus not null default 'NEW';
  reason             : String(1000); // Begründung des Anforderers

  // Bezug zu S/4
  businessPartner    : String(10); // Änderung: vorbelegt; Anlage: nach erfolgreichem Verbuchen zurückgeschrieben
  s4ReadAt           : Timestamp; // wann der S/4-Stand zum Vorbelegen gelesen wurde
  s4Snapshot         : LargeString; // dieser Stand als JSON — Grundlage für Alt/Neu-Vergleich und Konfliktprüfung

  // Workflow — gesetzt ausschließlich von den Actions (Phase 1d), nie vom Client
  requestedBy        : String(255); // wer eingereicht hat (kann vom Ersteller abweichen)
  requestedAt        : Timestamp;
  decidedBy          : String(255); // Freigeber oder Ablehnender; ≠ requestedBy (4-Augen-Prinzip)
  decidedAt          : Timestamp;
  decisionComment    : String(1000);
  postedAt           : Timestamp;

  // Staging-Daten des Lieferanten
  general            : Composition of one GeneralData;
  addresses          : Composition of many Addresses on addresses.request = $self;
  bankAccounts       : Composition of many BankAccounts on bankAccounts.request = $self;
  taxNumbers         : Composition of many TaxNumbers on taxNumbers.request = $self;
  roles              : Composition of many Roles on roles.request = $self;
  companyCodes       : Composition of many CompanyCodeData on companyCodes.request = $self;
  purchasingOrgs     : Composition of many PurchasingOrgData on purchasingOrgs.request = $self;

  // Antworten aus S/4 beim Verbuchen (Phase 1d) — vollständig, inkl. Ablehnungen durch SDQC-Regeln
  postingMessages    : Composition of many PostingMessages on postingMessages.request = $self;
}

/** Allgemeine Daten — genau ein Datensatz je Antrag. */
entity GeneralData : cuid {
  category           : Association to PartnerCategories default '2';
  organizationName1  : String(40);
  organizationName2  : String(40);
  organizationName3  : String(40);
  organizationName4  : String(40);
  firstName          : String(40); // nur bei natürlicher Person
  lastName           : String(40); // nur bei natürlicher Person
  searchTerm1        : String(20);
  searchTerm2        : String(20);
  correspondenceLanguage : Language;
  grouping           : String(4); // BP-Gruppierung (steuert u. a. den Nummernkreis in S/4)
}

entity Addresses : cuid {
  request            : Association to ChangeRequests;
  s4AddressId        : String(10); // bei Änderung: Adresse in S/4; leer = neue Adresse
  street             : String(60);
  houseNumber        : String(10);
  postalCode         : String(10);
  city               : String(40);
  country            : Country;
  region             : String(3);
  poBox              : String(10);
  poBoxPostalCode    : String(10);
  language           : Language;
  email              : String(241);
  phone              : String(30);
}

entity BankAccounts : cuid {
  request            : Association to ChangeRequests;
  bankId             : String(4); // Kennung der Bankverbindung beim BP (z. B. 0001)
  bankCountry        : Country;
  iban               : String(34);
  swiftCode          : String(11);
  bankName           : String(60);
  accountHolder      : String(60);
}

entity TaxNumbers : cuid {
  request            : Association to ChangeRequests;
  taxType            : String(4); // Steuernummertyp, z. B. DE0 = USt-IdNr. Deutschland (Customizing prüfen)
  taxNumber          : String(20);
}

entity Roles : cuid {
  request            : Association to ChangeRequests;
  role               : String(6); // BP-Rolle, z. B. FLVN00/FLVN01 (Customizing prüfen)
}

entity CompanyCodeData : cuid {
  request            : Association to ChangeRequests;
  companyCode        : String(4);
  reconciliationAccount : String(10);
  paymentTerms       : String(4);
  paymentMethods     : String(10);
  accountingClerk    : String(2);
}

entity PurchasingOrgData : cuid {
  request            : Association to ChangeRequests;
  purchasingOrganization : String(4);
  orderCurrency      : Currency;
  paymentTerms       : String(4);
  purchasingGroup    : String(3);
  incotermsClassification : String(3);
  incotermsLocation  : String(70);
  grBasedInvoiceVerification : Boolean default false; // wareneingangsbezogene Rechnungsprüfung
}

/** Meldung aus S/4 zu einem Verbuchungsversuch; bleibt erhalten, auch wenn ein späterer Versuch gelingt. */
entity PostingMessages : cuid, managed {
  request            : Association to ChangeRequests;
  severity           : String(10); // error | warning | info | success
  code               : String(40); // Meldungsnummer aus S/4, falls geliefert
  message            : String(1000);
  target             : String(255); // betroffenes Feld/Teilobjekt, falls geliefert
}
