// Phase 1a: sichert die Datenbank-Konfiguration je Profil ab.
// Die eigentlichen Tests (Statuslogik, Berechtigungen, Validierungen) folgen mit dem Datenmodell in Phase 1c/1d.
const cds = require('@sap/cds')

describe('Datenbank-Konfiguration', () => {
  test('Tests laufen gegen SQLite im Speicher, nie gegen eine Datei oder HANA', () => {
    const db = cds.env.requires.db
    expect(db.kind).toBe('sqlite')
    expect(db.credentials.url).toBe(':memory:')
  })
})
