// Änderungshistorie auf Feldebene (alt/neu, wer, wann) je Pflegeantrag.
// Umgesetzt vom Plugin @cap-js/change-tracking über Datenbank-Trigger — erfasst also jede Änderung,
// egal über welchen Weg sie kommt. Änderungen an Teilobjekten (Adresse, Bank, …) erscheinen am Antrag.
//
// Achtung (Plugin-Verhalten): Felder mit @PersonalData werden NICHT protokolliert, damit das Änderungsprotokoll
// kein Weg am Audit-Logging vorbei ist. Wer hier später @PersonalData ergänzt (z. B. für natürliche Personen),
// verliert für diese Felder die Historie und muss Audit-Logging einschalten.
using from './schema';
using { bp.cockpit as my } from './schema';

annotate my.ChangeRequests with @changelog: [requestNumber] {
  status          @changelog: [status.name];
  reason          @changelog;
  businessPartner @changelog;
  requestedBy     @changelog;
  decidedBy       @changelog;
  decisionComment @changelog;
  general         @changelog;
  addresses       @changelog;
  bankAccounts    @changelog;
  taxNumbers      @changelog;
  roles           @changelog;
  companyCodes    @changelog;
  purchasingOrgs  @changelog;
}

annotate my.GeneralData with @changelog: [organizationName1] {
  category               @changelog: [category.name];
  organizationName1      @changelog;
  organizationName2      @changelog;
  organizationName3      @changelog;
  organizationName4      @changelog;
  firstName              @changelog;
  lastName               @changelog;
  searchTerm1            @changelog;
  searchTerm2            @changelog;
  correspondenceLanguage @changelog;
  grouping               @changelog;
}

annotate my.Addresses with @changelog: [city, street] {
  street          @changelog;
  houseNumber     @changelog;
  postalCode      @changelog;
  city            @changelog;
  country         @changelog;
  region          @changelog;
  poBox           @changelog;
  poBoxPostalCode @changelog;
  language        @changelog;
  email           @changelog;
  phone           @changelog;
}

annotate my.BankAccounts with @changelog: [iban] {
  bankId        @changelog;
  bankCountry   @changelog;
  iban          @changelog;
  swiftCode     @changelog;
  bankName      @changelog;
  accountHolder @changelog;
}

annotate my.TaxNumbers with @changelog: [taxType] {
  taxType   @changelog;
  taxNumber @changelog;
}

annotate my.Roles with @changelog: [role] {
  role @changelog;
}

annotate my.CompanyCodeData with @changelog: [companyCode] {
  companyCode           @changelog;
  reconciliationAccount @changelog;
  paymentTerms          @changelog;
  paymentMethods        @changelog;
  accountingClerk       @changelog;
}

annotate my.PurchasingOrgData with @changelog: [purchasingOrganization] {
  purchasingOrganization     @changelog;
  orderCurrency              @changelog;
  paymentTerms               @changelog;
  purchasingGroup            @changelog;
  incotermsClassification    @changelog;
  incotermsLocation          @changelog;
  grBasedInvoiceVerification @changelog;
}
