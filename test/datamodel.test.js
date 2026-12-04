// Phase 1c: Datenmodell des Pflegeantrags, Draft und Änderungshistorie.
const path = require('node:path')
const cds = require('@sap/cds')

const { GET, POST, PATCH } = cds.test('serve', 'all', '--with-mocks', '--in-memory')
  .in(path.join(__dirname, '..'))

const BASE = '/odata/v4/cockpit'
const ALICE = { auth: { username: 'alice', password: '' } }
const BOB = { auth: { username: 'bob', password: '' } }

// Bearbeitet einen aktiven Antrag über den Draft-Weg, wie es Fiori Elements tut: Bearbeiten → Ändern → Sichern.
async function editAndActivate(id, user, change) {
  await POST(`${BASE}/ChangeRequests(ID=${id},IsActiveEntity=true)/CockpitService.draftEdit`, { PreserveChanges: true }, user)
  await change(`${BASE}/ChangeRequests(ID=${id},IsActiveEntity=false)`)
  await POST(`${BASE}/ChangeRequests(ID=${id},IsActiveEntity=false)/CockpitService.draftActivate`, {}, user)
}

describe('Code-Listen', () => {
  test('der Status kennt genau die Zustände des Statusmodells', async () => {
    const { data } = await GET(`${BASE}/RequestStatus?$orderby=code`, ALICE)
    expect(data.value.map((s) => s.code).sort()).toEqual(
      ['APPROVED', 'FAILED', 'IN_REVIEW', 'NEW', 'POSTED', 'REJECTED', 'SUBMITTED'])
  })

  test('nur Abgelehnt und Verbucht sind Endzustände — ein fehlerhafter Antrag kann erneut verbucht werden', async () => {
    const { data } = await GET(`${BASE}/RequestStatus?$filter=isFinal eq true`, ALICE)
    expect(data.value.map((s) => s.code).sort()).toEqual(['POSTED', 'REJECTED'])
  })
})

describe('Anlegen eines Antrags über Draft', () => {
  test('legt Kopf und alle Teilbereiche in einem Zug an', async () => {
    const { data: draft } = await POST(`${BASE}/ChangeRequests`, {
      requestType_code: 'CREATE',
      reason: 'Testlieferant',
      general: { organizationName1: 'Test GmbH', category_code: '2' },
      addresses: [{ street: 'Teststraße', houseNumber: '1', postalCode: '40210', city: 'Düsseldorf', country_code: 'DE' }],
      bankAccounts: [{ bankId: '0001', bankCountry_code: 'DE', iban: 'DE29360400390123456789' }],
      taxNumbers: [{ taxType: 'DE0', taxNumber: 'DE123456788' }],
      roles: [{ role: 'FLVN00' }, { role: 'FLVN01' }],
      companyCodes: [{ companyCode: '1010', reconciliationAccount: '21100000', paymentTerms: '0001' }],
      purchasingOrgs: [{ purchasingOrganization: '1010', orderCurrency_code: 'EUR' }],
    }, ALICE)
    await POST(`${BASE}/ChangeRequests(ID=${draft.ID},IsActiveEntity=false)/CockpitService.draftActivate`, {}, ALICE)

    const { data } = await GET(`${BASE}/ChangeRequests(ID=${draft.ID},IsActiveEntity=true)` +
      '?$expand=general,addresses,bankAccounts,taxNumbers,roles,companyCodes,purchasingOrgs', ALICE)
    expect(data.general.organizationName1).toBe('Test GmbH')
    expect(data.addresses).toHaveLength(1)
    expect(data.bankAccounts[0].iban).toBe('DE29360400390123456789')
    expect(data.taxNumbers[0].taxNumber).toBe('DE123456788')
    expect(data.roles).toHaveLength(2)
    expect(data.companyCodes[0].companyCode).toBe('1010')
    expect(data.purchasingOrgs[0].orderCurrency_code).toBe('EUR')
  })

  test('ein neuer Antrag beginnt als Entwurf — Workflow-Felder kann der Client nicht vorbelegen', async () => {
    const { data: draft } = await POST(`${BASE}/ChangeRequests`, {
      requestType_code: 'CREATE',
      status_code: 'POSTED',
      decidedBy: 'alice',
      businessPartner: '9999999',
    }, ALICE)
    await POST(`${BASE}/ChangeRequests(ID=${draft.ID},IsActiveEntity=false)/CockpitService.draftActivate`, {}, ALICE)
    const { data } = await GET(`${BASE}/ChangeRequests(ID=${draft.ID},IsActiveEntity=true)`, ALICE)
    expect(data.status_code).toBe('NEW')
    expect(data.decidedBy).toBeNull()
    expect(data.businessPartner).toBeNull()
  })

  test('Felder sind so lang wie in S/4 — längere Werte werden abgewiesen statt beim Verbuchen abgeschnitten', async () => {
    await expect(POST(`${BASE}/ChangeRequests`, {
      requestType_code: 'CREATE',
      general: { organizationName1: 'X'.repeat(41) },
    }, ALICE)).rejects.toThrow(/400 - .*not a valid String\(40\)/)
  })
})

describe('Änderungshistorie auf Feldebene', () => {
  const REQ = 'a1000000-0000-4000-8000-000000000001' // Beispielantrag BPA-000001 (Entwurf)

  test('protokolliert alt/neu, wer und wann — auch für Teilbereiche wie die Bankverbindung', async () => {
    const before = Date.now()
    await editAndActivate(REQ, BOB, async (draft) => {
      await PATCH(draft, { reason: 'Begründung präzisiert' }, BOB)
      await PATCH(`${draft}/bankAccounts(ID=d1000000-0000-4000-8000-000000000001,IsActiveEntity=false)`,
        { iban: 'DE03300500000777888999' }, BOB)
    })

    const { data } = await GET(`${BASE}/ChangeRequests(ID=${REQ},IsActiveEntity=true)/changes?$expand=children`, BOB)
    const reason = data.value.find((c) => c.attribute === 'reason')
    expect(reason).toMatchObject({
      valueChangedFrom: 'Neuer Lieferant für Kartonagen, Ausschreibung Q1 gewonnen',
      valueChangedTo: 'Begründung präzisiert',
      createdBy: 'bob',
    })
    expect(new Date(reason.createdAt).getTime()).toBeGreaterThanOrEqual(before - 1000)

    const bankChanges = data.value.flatMap((c) => c.children ?? []).filter((c) => c.attribute === 'iban')
    expect(bankChanges).toHaveLength(1)
    expect(bankChanges[0]).toMatchObject({
      valueChangedFrom: 'DE29360400390123456789',
      valueChangedTo: 'DE03300500000777888999',
      createdBy: 'bob',
    })
  })

  test('unveränderte Felder erzeugen keinen Eintrag', async () => {
    const { data } = await GET(`${BASE}/ChangeRequests(ID=${REQ},IsActiveEntity=true)/changes`, BOB)
    expect(data.value.some((c) => c.attribute === 'requestNumber')).toBe(false)
    expect(data.value.some((c) => c.attribute === 'street')).toBe(false)
  })
})

