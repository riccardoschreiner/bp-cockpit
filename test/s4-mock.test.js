// Phase 1b: der gemockte S/4-Service API_BUSINESS_PARTNER.
// Er ersetzt lokal und in Tests das echte S/4; das Cockpit soll ihn genauso ansprechen wie später das echte System.
const fs = require('node:fs')
const path = require('node:path')
const cds = require('@sap/cds')

const DATA_DIR = path.join(__dirname, '..', 'srv', 'external', 'data')
const PREFIX = 'API_BUSINESS_PARTNER-'

describe('Testdaten des S/4-Mocks', () => {
  // Konvention aus CLAUDE.md: keine erfundenen SAP-Felder. Eine CSV-Spalte, die es in der EDMX nicht gibt,
  // würde der Mock still schlucken — das echte S/4 aber nicht kennen.
  test('jede CSV-Spalte existiert in den offiziellen Metadaten', async () => {
    const csn = await cds.load(path.join(__dirname, '..', 'srv', 'external', 'API_BUSINESS_PARTNER'))
    const files = fs.readdirSync(DATA_DIR).filter((f) => f.startsWith(PREFIX) && f.endsWith('.csv'))
    expect(files.length).toBeGreaterThan(0)
    for (const file of files) {
      const entity = csn.definitions[`API_BUSINESS_PARTNER.${file.slice(PREFIX.length, -4)}`]
      expect({ file, known: Boolean(entity) }).toEqual({ file, known: true })
      const header = fs.readFileSync(path.join(DATA_DIR, file), 'utf8').split('\n')[0].split(';')
      const unknown = header.filter((col) => !(col in entity.elements))
      expect({ file, unknown }).toEqual({ file, unknown: [] })
    }
  })
})

describe('Lesen aus dem gemockten S/4', () => {
  // --with-mocks: dieselbe Betriebsart wie `cds watch` — S/4 wird aus srv/external/data bedient, nicht angerufen
  cds.test('serve', 'all', '--with-mocks', '--in-memory').in(path.join(__dirname, '..'))
  let s4

  beforeAll(async () => {
    s4 = await cds.connect.to('API_BUSINESS_PARTNER')
  })

  test('läuft gegen den Mock, nicht gegen ein entferntes System', () => {
    expect(s4.kind).not.toBe('odata-v2')
    expect(s4.options.credentials).toBeUndefined()
  })

  test('liefert einen Lieferanten mit allen Teilbereichen, die das Vorbelegen braucht', async () => {
    const { A_BusinessPartner, A_BusinessPartnerAddress, A_BusinessPartnerBank, A_BusinessPartnerTaxNumber,
      A_BusinessPartnerRole, A_Supplier, A_SupplierCompany, A_SupplierPurchasingOrg } = s4.entities
    const bp = '1000101'
    const [general, addresses, banks, taxes, roles, supplier, companies, purchOrgs] = await Promise.all([
      s4.run(SELECT.one.from(A_BusinessPartner).where({ BusinessPartner: bp })),
      s4.run(SELECT.from(A_BusinessPartnerAddress).where({ BusinessPartner: bp })),
      s4.run(SELECT.from(A_BusinessPartnerBank).where({ BusinessPartner: bp })),
      s4.run(SELECT.from(A_BusinessPartnerTaxNumber).where({ BusinessPartner: bp })),
      s4.run(SELECT.from(A_BusinessPartnerRole).where({ BusinessPartner: bp })),
      s4.run(SELECT.one.from(A_Supplier).where({ Supplier: bp })),
      s4.run(SELECT.from(A_SupplierCompany).where({ Supplier: bp })),
      s4.run(SELECT.from(A_SupplierPurchasingOrg).where({ Supplier: bp })),
    ])
    expect(general.OrganizationBPName1).toBe('Müller Präzisionstechnik GmbH')
    expect(addresses).toHaveLength(1)
    expect(addresses[0]).toMatchObject({ CityName: 'Wuppertal', PostalCode: '42103', Country: 'DE' })
    expect(banks[0].IBAN).toMatch(/^DE\d{20}$/)
    expect(taxes[0]).toMatchObject({ BPTaxType: 'DE0', BPTaxNumber: 'DE123456788' })
    expect(roles.map((r) => r.BusinessPartnerRole).sort()).toEqual(['FLVN00', 'FLVN01'])
    expect(supplier.VATRegistration).toBe('DE123456788')
    expect(companies.map((c) => c.CompanyCode).sort()).toEqual(['1010', '1020'])
    expect(purchOrgs.map((p) => p.PurchasingOrganization).sort()).toEqual(['1010', '1020'])
  })

  test('enthält die bewusst angelegten Dubletten-Fälle', async () => {
    const { A_BusinessPartnerAddress, A_BusinessPartnerTaxNumber } = s4.entities
    const sameAddress = await s4.run(SELECT.from(A_BusinessPartnerAddress)
      .where({ PostalCode: '42103', StreetName: 'Friedrich-Engels-Allee', HouseNumber: '88' }))
    expect(sameAddress.map((a) => a.BusinessPartner).sort()).toEqual(['1000101', '1000102'])
    const sameVat = await s4.run(SELECT.from(A_BusinessPartnerTaxNumber).where({ BPTaxNumber: 'DE204567898' }))
    expect(sameVat.map((t) => t.BusinessPartner).sort()).toEqual(['1000103', '1000104'])
  })
})
