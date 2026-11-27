/** @type {import('jest').Config} */
module.exports = {
  testEnvironment: 'node',
  testMatch: ['<rootDir>/test/**/*.test.js'],
  // cds.test startet je Datei einen Server; parallele Worker teilen sich sonst Ports und In-Memory-DB nicht sauber
  maxWorkers: 1,
}
