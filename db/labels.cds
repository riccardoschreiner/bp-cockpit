// Feld- und Entitätsbezeichnungen (Texte in _i18n/i18n.properties).
// Hier und nicht erst in der App, weil auch die Änderungshistorie sie anzeigt.
using { bp.cockpit as my } from './schema';

annotate my.ChangeRequests with @title: '{i18n>ChangeRequest}' {
  requestNumber   @title: '{i18n>RequestNumber}';
  requestType     @title: '{i18n>RequestType}';
  status          @title: '{i18n>Status}';
  reason          @title: '{i18n>Reason}' @UI.MultiLineText;
  businessPartner @title: '{i18n>BusinessPartner}';
  s4ReadAt        @title: '{i18n>S4ReadAt}';
  s4Snapshot      @title: '{i18n>S4Snapshot}' @UI.Hidden;
  requestedBy     @title: '{i18n>RequestedBy}';
  requestedAt     @title: '{i18n>RequestedAt}';
  decidedBy       @title: '{i18n>DecidedBy}';
  decidedAt       @title: '{i18n>DecidedAt}';
  decisionComment @title: '{i18n>DecisionComment}' @UI.MultiLineText;
  postedAt        @title: '{i18n>PostedAt}';
}

annotate my.GeneralData with @title: '{i18n>GeneralData}' {
  category               @title: '{i18n>Category}';
  organizationName1      @title: '{i18n>OrganizationName1}';
  organizationName2      @title: '{i18n>OrganizationName2}';
  organizationName3      @title: '{i18n>OrganizationName3}';
  organizationName4      @title: '{i18n>OrganizationName4}';
  firstName              @title: '{i18n>FirstName}';
  lastName               @title: '{i18n>LastName}';
  searchTerm1            @title: '{i18n>SearchTerm1}';
  searchTerm2            @title: '{i18n>SearchTerm2}';
  correspondenceLanguage @title: '{i18n>CorrespondenceLanguage}';
  grouping               @title: '{i18n>Grouping}';
}

annotate my.Addresses with @title: '{i18n>Address}' {
  s4AddressId     @title: '{i18n>S4AddressId}';
  street          @title: '{i18n>Street}';
  houseNumber     @title: '{i18n>HouseNumber}';
  postalCode      @title: '{i18n>PostalCode}';
  city            @title: '{i18n>City}';
  country         @title: '{i18n>Country}';
  region          @title: '{i18n>Region}';
  poBox           @title: '{i18n>POBox}';
  poBoxPostalCode @title: '{i18n>POBoxPostalCode}';
  language        @title: '{i18n>Language}';
  email           @title: '{i18n>Email}';
  phone           @title: '{i18n>Phone}';
}

annotate my.BankAccounts with @title: '{i18n>BankAccount}' {
  bankId        @title: '{i18n>BankId}';
  bankCountry   @title: '{i18n>BankCountry}';
  iban          @title: '{i18n>IBAN}';
  swiftCode     @title: '{i18n>SwiftCode}';
  bankName      @title: '{i18n>BankName}';
  accountHolder @title: '{i18n>AccountHolder}';
}

annotate my.TaxNumbers with @title: '{i18n>TaxNumber}' {
  taxType   @title: '{i18n>TaxType}';
  taxNumber @title: '{i18n>TaxNumber}';
}

annotate my.Roles with @title: '{i18n>Role}' {
  role @title: '{i18n>Role}';
}

annotate my.CompanyCodeData with @title: '{i18n>CompanyCodeData}' {
  companyCode           @title: '{i18n>CompanyCode}';
  reconciliationAccount @title: '{i18n>ReconciliationAccount}';
  paymentTerms          @title: '{i18n>PaymentTerms}';
  paymentMethods        @title: '{i18n>PaymentMethods}';
  accountingClerk       @title: '{i18n>AccountingClerk}';
}

annotate my.PurchasingOrgData with @title: '{i18n>PurchasingOrgData}' {
  purchasingOrganization     @title: '{i18n>PurchasingOrganization}';
  orderCurrency              @title: '{i18n>OrderCurrency}';
  paymentTerms               @title: '{i18n>PaymentTerms}';
  purchasingGroup            @title: '{i18n>PurchasingGroup}';
  incotermsClassification    @title: '{i18n>IncotermsClassification}';
  incotermsLocation          @title: '{i18n>IncotermsLocation}';
  grBasedInvoiceVerification @title: '{i18n>GrBasedInvoiceVerification}';
}

annotate my.PostingMessages with @title: '{i18n>PostingMessage}' {
  severity @title: '{i18n>Severity}';
  code     @title: '{i18n>MessageCode}';
  message  @title: '{i18n>Message}';
  target   @title: '{i18n>Target}';
}
