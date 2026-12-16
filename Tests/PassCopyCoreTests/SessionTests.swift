import Foundation
import Testing
@testable import PassCopyCore

@MainActor
@Suite struct SessionTests {
    let dir = makeTempDir()
    var url: URL { dir.appendingPathComponent("vault.passcopy") }

    func makeSession(
        url: URL? = nil,
        keyStore: FakeKeyStore = FakeKeyStore(),
        biometrics: FakeBiometrics = FakeBiometrics(),
        now: @escaping () -> Date = Date.init
    ) -> Session {
        Session(file: VaultFile(url: url ?? self.url), keyStore: keyStore, biometrics: biometrics, iterations: 1_000, now: now)
    }

    @Test func initialStateNoVault() {
        let s = makeSession()
        #expect(s.state == .noVault)
        #expect(s.items.isEmpty)
    }

    @Test func initialStateLockedWhenFileExists() throws {
        try makeSession().createVault(masterPassword: "password1")
        #expect(makeSession().state == .locked)
    }

    @Test func createVaultRejectsShortPassword() {
        let s = makeSession()
        #expect(throws: VaultError.passwordTooShort) { try s.createVault(masterPassword: "1234567") }
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(s.state == .noVault)
    }

    @Test func createThenAddPersistsAcrossSessions() throws {
        let s = makeSession()
        try s.createVault(masterPassword: "password1")
        #expect(s.state == .unlocked)
        let added = try s.add(ItemDraft(title: "VPN", password: "pw"))
        let s2 = makeSession()
        try s2.unlock(masterPassword: "password1")
        #expect(s2.items == [added])
    }

    @Test func unlockWrongPassword() throws {
        try makeSession().createVault(masterPassword: "password1")
        let s = makeSession()
        #expect(throws: VaultError.wrongPassword) { try s.unlock(masterPassword: "nope-nope") }
        #expect(s.state == .locked)
    }

    @Test func lockClearsItems() throws {
        let s = makeSession()
        try s.createVault(masterPassword: "password1")
        try s.add(ItemDraft(title: "VPN", password: "pw"))
        s.lock()
        #expect(s.items.isEmpty)
        #expect(s.state == .locked)
        #expect(throws: VaultError.locked) { try s.add(ItemDraft(title: "X", password: "y")) }
    }

    @Test func updateAndDelete() throws {
        var clock = Date(timeIntervalSince1970: 1_000)
        let s = makeSession(now: { clock })
        try s.createVault(masterPassword: "password1")
        var a = try s.add(ItemDraft(title: "A", password: "a"))
        let b = try s.add(ItemDraft(title: "B", password: "b"))
        clock = Date(timeIntervalSince1970: 2_000)
        a.password = "a2"
        try s.update(a)
        try s.delete(id: b.id)
        let s2 = makeSession()
        try s2.unlock(masterPassword: "password1")
        #expect(s2.items.count == 1)
        #expect(s2.items[0].password == "a2")
        #expect(s2.items[0].updatedAt == Date(timeIntervalSince1970: 2_000))
        #expect(s2.items[0].createdAt == Date(timeIntervalSince1970: 1_000))
    }

    @Test func markUsedSetsLastUsedAt() throws {
        let t = Date(timeIntervalSince1970: 5_000)
        let s = makeSession(now: { t })
        try s.createVault(masterPassword: "password1")
        let a = try s.add(ItemDraft(title: "A", password: "a"))
        try s.markUsed(id: a.id)
        #expect(s.items[0].lastUsedAt == t)
    }

    @Test func changeMasterPassword() throws {
        let s = makeSession()
        try s.createVault(masterPassword: "password1")
        try s.add(ItemDraft(title: "A", password: "a"))
        #expect(throws: VaultError.wrongPassword) { try s.changeMasterPassword(current: "bad-bad-bad", new: "password2") }
        #expect(throws: VaultError.passwordTooShort) { try s.changeMasterPassword(current: "password1", new: "short") }
        try s.changeMasterPassword(current: "password1", new: "password2")
        let s2 = makeSession()
        #expect(throws: VaultError.wrongPassword) { try s2.unlock(masterPassword: "password1") }
        try s2.unlock(masterPassword: "password2")
        #expect(s2.items.count == 1)
    }

    @Test func biometricUnlockFlow() async throws {
        let ks = FakeKeyStore()
        let s = makeSession(keyStore: ks)
        try s.createVault(masterPassword: "password1")
        try s.add(ItemDraft(title: "A", password: "a"))
        try s.setBiometricUnlock(enabled: true, masterPassword: "password1")
        #expect(ks.hasKey)
        #expect(s.isBiometricUnlockEnabled)
        s.lock()
        try await s.unlockWithBiometrics()
        #expect(s.state == .unlocked)
        #expect(s.items.count == 1)
        try s.setBiometricUnlock(enabled: false, masterPassword: "password1")
        #expect(!ks.hasKey)
    }

    @Test func setBiometricUnlockRequiresCorrectPassword() throws {
        let ks = FakeKeyStore()
        let s = makeSession(keyStore: ks)
        try s.createVault(masterPassword: "password1")
        #expect(throws: VaultError.wrongPassword) { try s.setBiometricUnlock(enabled: true, masterPassword: "wrong-wrong") }
        #expect(!ks.hasKey)
    }

    @Test func biometricUnlockUnavailableWithoutKey() async throws {
        try makeSession().createVault(masterPassword: "password1")
        let s = makeSession()
        await #expect(throws: VaultError.biometricsUnavailable) { try await s.unlockWithBiometrics() }
    }

    @Test func biometricCancelKeepsLocked() async throws {
        let ks = FakeKeyStore()
        let s = makeSession(keyStore: ks, biometrics: FakeBiometrics(shouldSucceed: false))
        try s.createVault(masterPassword: "password1")
        try s.setBiometricUnlock(enabled: true, masterPassword: "password1")
        s.lock()
        await #expect(throws: (any Error).self) { try await s.unlockWithBiometrics() }
        #expect(s.state == .locked)
        #expect(ks.hasKey)
    }

    @Test func staleBiometricKeyIsDeleted() async throws {
        let ks = FakeKeyStore()
        try makeSession().createVault(masterPassword: "password1")
        ks.stored = VaultCrypto.randomBytes(32)
        let s = makeSession(keyStore: ks)
        await #expect(throws: VaultError.biometricKeyInvalid) { try await s.unlockWithBiometrics() }
        #expect(!ks.hasKey)
        #expect(s.state == .locked)
        try s.unlock(masterPassword: "password1")
        #expect(s.state == .unlocked)
    }

    @Test func exportImportRoundTrip() throws {
        let a = makeSession(url: dir.appendingPathComponent("a.passcopy"))
        try a.createVault(masterPassword: "aaaaaaaa")
        try a.add(ItemDraft(title: "A1", password: "1"))
        try a.add(ItemDraft(title: "A2", password: "2"))
        let exportURL = dir.appendingPathComponent("export.passcopy")
        try a.exportVault(to: exportURL)

        let bURL = dir.appendingPathComponent("b.passcopy")
        let b = makeSession(url: bURL)
        try b.createVault(masterPassword: "bbbbbbbb")
        try b.add(ItemDraft(title: "B1", password: "1"))
        let preview = try b.previewImport(from: exportURL, password: "aaaaaaaa")
        #expect(preview.importedCount == 2)
        #expect(preview.currentCount == 1)
        try b.commitImport(preview)
        #expect(b.items == a.items)

        let b2 = makeSession(url: bURL)
        #expect(throws: VaultError.wrongPassword) { try b2.unlock(masterPassword: "bbbbbbbb") }
        try b2.unlock(masterPassword: "aaaaaaaa")
        #expect(b2.items == a.items)
    }

    @Test func importWorksWithoutExistingVault() throws {
        let a = makeSession(url: dir.appendingPathComponent("a.passcopy"))
        try a.createVault(masterPassword: "aaaaaaaa")
        try a.add(ItemDraft(title: "A1", password: "1"))
        let exportURL = dir.appendingPathComponent("export.passcopy")
        try a.exportVault(to: exportURL)
        let b = makeSession()
        #expect(b.state == .noVault)
        let preview = try b.previewImport(from: exportURL, password: "aaaaaaaa")
        #expect(preview.currentCount == 0)
        try b.commitImport(preview)
        #expect(b.state == .unlocked)
        #expect(b.items.count == 1)
    }

    @Test func importWrongPassword() throws {
        let a = makeSession(url: dir.appendingPathComponent("a.passcopy"))
        try a.createVault(masterPassword: "aaaaaaaa")
        let exportURL = dir.appendingPathComponent("export.passcopy")
        try a.exportVault(to: exportURL)
        let b = makeSession()
        try b.createVault(masterPassword: "bbbbbbbb")
        try b.add(ItemDraft(title: "B1", password: "1"))
        #expect(throws: VaultError.wrongPassword) { try b.previewImport(from: exportURL, password: "nope-nope") }
        #expect(b.items.count == 1)
    }

    @Test func corruptedFileOnUnlock() throws {
        try Data("{".utf8).write(to: url)
        let s = makeSession()
        #expect(s.state == .locked)
        #expect(throws: VaultError.corrupted) { try s.unlock(masterPassword: "password1") }
        #expect(try Data(contentsOf: url) == Data("{".utf8))
    }

    @Test func commitImportRefreshesBiometricKey() async throws {
        let a = makeSession(url: dir.appendingPathComponent("a.passcopy"))
        try a.createVault(masterPassword: "aaaaaaaa")
        try a.add(ItemDraft(title: "A1", password: "1"))
        let exportURL = dir.appendingPathComponent("export.passcopy")
        try a.exportVault(to: exportURL)

        let ks = FakeKeyStore()
        let b = makeSession(keyStore: ks)
        try b.createVault(masterPassword: "bbbbbbbb")
        try b.setBiometricUnlock(enabled: true, masterPassword: "bbbbbbbb")
        try b.commitImport(try b.previewImport(from: exportURL, password: "aaaaaaaa"))
        b.lock()
        try await b.unlockWithBiometrics()
        #expect(b.items.map(\.title) == ["A1"])
    }

    @Test func lockDuringBiometricPromptStaysLocked() async throws {
        let ks = FakeKeyStore()
        let bio = FakeBiometrics()
        let s = makeSession(keyStore: ks, biometrics: bio)
        try s.createVault(masterPassword: "password1")
        try s.setBiometricUnlock(enabled: true, masterPassword: "password1")
        s.lock()
        bio.duringPrompt = { s.lock() } // e.g. screen locks while the prompt is up
        await #expect(throws: VaultError.locked) { try await s.unlockWithBiometrics() }
        #expect(s.state == .locked)
        #expect(s.items.isEmpty)
    }

    @Test func commitImportAfterLockIsRejected() throws {
        let a = makeSession(url: dir.appendingPathComponent("a.passcopy"))
        try a.createVault(masterPassword: "aaaaaaaa")
        let exportURL = dir.appendingPathComponent("export.passcopy")
        try a.exportVault(to: exportURL)
        let b = makeSession()
        try b.createVault(masterPassword: "bbbbbbbb")
        let before = try Data(contentsOf: url)
        let preview = try b.previewImport(from: exportURL, password: "aaaaaaaa")
        b.lock()
        #expect(throws: VaultError.locked) { try b.commitImport(preview) }
        #expect(b.state == .locked)
        #expect(try Data(contentsOf: url) == before)
    }

    @Test func commitImportSurvivesKeychainFailure() throws {
        let a = makeSession(url: dir.appendingPathComponent("a.passcopy"))
        try a.createVault(masterPassword: "aaaaaaaa")
        try a.add(ItemDraft(title: "A1", password: "1"))
        let exportURL = dir.appendingPathComponent("export.passcopy")
        try a.exportVault(to: exportURL)

        let ks = FakeKeyStore()
        let b = makeSession(keyStore: ks)
        try b.createVault(masterPassword: "bbbbbbbb")
        try b.setBiometricUnlock(enabled: true, masterPassword: "bbbbbbbb")
        ks.failSaves = true
        try b.commitImport(try b.previewImport(from: exportURL, password: "aaaaaaaa"))
        #expect(!b.isBiometricUnlockEnabled)
        try b.add(ItemDraft(title: "B-new", password: "2"))

        let reloaded = makeSession()
        try reloaded.unlock(masterPassword: "aaaaaaaa")
        #expect(Set(reloaded.items.map(\.title)) == ["A1", "B-new"])
    }
}
