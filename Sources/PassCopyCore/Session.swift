import CryptoKit
import Foundation
import Observation

/// Result of decrypting a vault file chosen for import; pass to `Session.commitImport`.
public struct ImportPreview {
    public let importedCount: Int
    public let currentCount: Int
    let envelope: VaultEnvelope
    let vaultKey: SymmetricKey
    let items: [Item]
}

/// Owns the vault lifecycle: create, lock/unlock, CRUD, password change, export/import.
/// Decrypted items exist only in memory while `state == .unlocked`.
@MainActor @Observable
public final class Session {
    public enum State: Equatable { case noVault, locked, unlocked }

    public static let minimumPasswordLength = 8

    public private(set) var state: State
    public private(set) var items: [Item] = []
    /// Mirrors the key store so SwiftUI can observe it.
    public private(set) var isBiometricUnlockEnabled: Bool

    @ObservationIgnored private let file: VaultFile
    @ObservationIgnored private let keyStore: VaultKeyStore
    @ObservationIgnored private let biometrics: BiometricAuthenticating
    @ObservationIgnored private let iterations: Int
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var vaultKey: SymmetricKey?
    @ObservationIgnored private var envelope: VaultEnvelope?
    /// Bumped by every `lock()`; async unlocks that straddle a lock are discarded.
    @ObservationIgnored private var lockGeneration = 0

    public init(file: VaultFile, keyStore: VaultKeyStore, biometrics: BiometricAuthenticating,
                iterations: Int = VaultCrypto.defaultIterations, now: @escaping () -> Date = Date.init) {
        self.file = file
        self.keyStore = keyStore
        self.biometrics = biometrics
        self.iterations = iterations
        self.now = now
        self.state = file.exists ? .locked : .noVault
        self.isBiometricUnlockEnabled = keyStore.hasKey
    }

    public var isBiometricsAvailable: Bool { biometrics.isAvailable }

    // MARK: - Lifecycle

    public func createVault(masterPassword: String) throws {
        try Self.validate(masterPassword)
        let key = VaultCrypto.newVaultKey()
        let env = try VaultCrypto.create(items: [], vaultKey: key, password: masterPassword, iterations: iterations)
        try file.write(env)
        try? keyStore.delete()
        isBiometricUnlockEnabled = false
        becomeUnlocked(envelope: env, key: key, items: [])
    }

    public func unlock(masterPassword: String) throws {
        guard file.exists else { throw VaultError.noVault }
        let env = try file.read()
        let key = try VaultCrypto.unwrapKey(env, password: masterPassword)
        let items = try VaultCrypto.openItems(env, vaultKey: key)
        becomeUnlocked(envelope: env, key: key, items: items)
    }

    public func unlockWithBiometrics() async throws {
        guard keyStore.hasKey, biometrics.isAvailable else { throw VaultError.biometricsUnavailable }
        let generation = lockGeneration
        try await biometrics.authenticate(reason: "unlock PassCopy")
        guard generation == lockGeneration else { throw VaultError.locked }
        guard let raw = try keyStore.load() else { throw VaultError.biometricsUnavailable }
        let env = try file.read()
        let key = SymmetricKey(data: raw)
        do {
            let items = try VaultCrypto.openItems(env, vaultKey: key)
            becomeUnlocked(envelope: env, key: key, items: items)
        } catch {
            try? keyStore.delete()
            isBiometricUnlockEnabled = false
            throw VaultError.biometricKeyInvalid
        }
    }

    public func lock() {
        lockGeneration += 1
        items = []
        vaultKey = nil
        envelope = nil
        if state == .unlocked { state = .locked }
    }

    // MARK: - CRUD

    @discardableResult
    public func add(_ draft: ItemDraft) throws -> Item {
        let t = now()
        let item = Item(title: draft.title, password: draft.password, username: draft.username,
                        website: draft.website, notes: draft.notes, createdAt: t, updatedAt: t)
        try save(items + [item])
        return item
    }

    public func update(_ item: Item) throws {
        var updated = item
        updated.updatedAt = now()
        try save(items.map { $0.id == item.id ? updated : $0 })
    }

    public func delete(id: Item.ID) throws {
        try save(items.filter { $0.id != id })
    }

    public func markUsed(id: Item.ID) throws {
        let t = now()
        try save(items.map { item in
            guard item.id == id else { return item }
            var copy = item
            copy.lastUsedAt = t
            return copy
        })
    }

    // MARK: - Security settings

    public func changeMasterPassword(current: String, new: String) throws {
        let (env, key) = try unlockedState()
        _ = try VaultCrypto.unwrapKey(env, password: current)
        try Self.validate(new)
        let rewrapped = try VaultCrypto.rewrap(env, vaultKey: key, newPassword: new, iterations: iterations)
        try file.write(rewrapped)
        envelope = rewrapped
    }

    public func setBiometricUnlock(enabled: Bool, masterPassword: String) throws {
        let (env, key) = try unlockedState()
        _ = try VaultCrypto.unwrapKey(env, password: masterPassword)
        if enabled {
            try keyStore.save(key.withUnsafeBytes { Data($0) })
        } else {
            try keyStore.delete()
        }
        isBiometricUnlockEnabled = keyStore.hasKey
    }

    // MARK: - Export / import

    public func exportVault(to url: URL) throws {
        let (env, _) = try unlockedState()
        try VaultFile.write(VaultCrypto.encode(env), to: url)
    }

    public func previewImport(from url: URL, password: String) throws -> ImportPreview {
        let data: Data
        do { data = try Data(contentsOf: url) } catch { throw VaultError.corrupted }
        let env = try VaultCrypto.decode(data)
        let key = try VaultCrypto.unwrapKey(env, password: password)
        let imported = try VaultCrypto.openItems(env, vaultKey: key)
        return ImportPreview(importedCount: imported.count, currentCount: items.count,
                             envelope: env, vaultKey: key, items: imported)
    }

    /// Replaces the vault. Requires the current vault to be unlocked (or no vault yet).
    public func commitImport(_ preview: ImportPreview) throws {
        guard state != .locked else { throw VaultError.locked }
        let refreshBiometricKey = keyStore.hasKey
        try file.write(preview.envelope)
        // The file is now the imported vault: memory must follow before anything else can fail.
        becomeUnlocked(envelope: preview.envelope, key: preview.vaultKey, items: preview.items)
        if refreshBiometricKey {
            do {
                try keyStore.save(preview.vaultKey.withUnsafeBytes { Data($0) })
            } catch {
                try? keyStore.delete()
            }
            isBiometricUnlockEnabled = keyStore.hasKey
        }
    }

    // MARK: - Private

    private static func validate(_ password: String) throws {
        guard password.count >= minimumPasswordLength else { throw VaultError.passwordTooShort }
    }

    private func unlockedState() throws -> (VaultEnvelope, SymmetricKey) {
        guard state == .unlocked, let env = envelope, let key = vaultKey else { throw VaultError.locked }
        return (env, key)
    }

    /// Encrypts and writes first; in-memory state changes only after the write succeeds.
    private func save(_ newItems: [Item]) throws {
        let (env, key) = try unlockedState()
        let resealed = try VaultCrypto.reseal(env, items: newItems, vaultKey: key)
        try file.write(resealed)
        envelope = resealed
        items = newItems
    }

    private func becomeUnlocked(envelope: VaultEnvelope, key: SymmetricKey, items: [Item]) {
        self.envelope = envelope
        self.vaultKey = key
        self.items = items
        self.isBiometricUnlockEnabled = keyStore.hasKey
        self.state = .unlocked
    }
}
