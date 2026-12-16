import CryptoKit
import Foundation
import Testing
@testable import PassCopyCore

private let iters = 1_000

private func sampleItems() -> [Item] {
    [
        Item(title: "GitLab", password: "s3cret!"),
        Item(title: "Jenkins", password: "hunter2", username: "jdoe", website: "ci.corp"),
    ]
}

@Suite struct VaultCryptoTests {
    @Test func roundTrip() throws {
        let items = sampleItems()
        let key = VaultCrypto.newVaultKey()
        let env = try VaultCrypto.create(items: items, vaultKey: key, password: "master-pass", iterations: iters)
        let unwrapped = try VaultCrypto.unwrapKey(env, password: "master-pass")
        #expect(try VaultCrypto.openItems(env, vaultKey: unwrapped) == items)
        #expect(env.version == VaultCrypto.currentVersion)
        #expect(env.kdf.algorithm == "PBKDF2-HMAC-SHA256")
        #expect(env.kdf.salt.count == 16)
    }

    @Test func wrongPasswordRejected() throws {
        let env = try VaultCrypto.create(items: sampleItems(), vaultKey: VaultCrypto.newVaultKey(), password: "master-pass", iterations: iters)
        #expect(throws: VaultError.wrongPassword) { try VaultCrypto.unwrapKey(env, password: "wrong") }
    }

    @Test func unicodeRoundTrip() throws {
        let items = [Item(title: "公司 VPN 🚀", password: "密码🔑")]
        let pw = "密码🔑pässwörd"
        let env = try VaultCrypto.create(items: items, vaultKey: VaultCrypto.newVaultKey(), password: pw, iterations: iters)
        let decoded = try VaultCrypto.decode(VaultCrypto.encode(env))
        let key = try VaultCrypto.unwrapKey(decoded, password: pw)
        #expect(try VaultCrypto.openItems(decoded, vaultKey: key) == items)
    }

    @Test func resealKeepsWrappedKey() throws {
        let key = VaultCrypto.newVaultKey()
        let env = try VaultCrypto.create(items: sampleItems(), vaultKey: key, password: "master-pass", iterations: iters)
        let newItems = [Item(title: "Only", password: "one")]
        let resealed = try VaultCrypto.reseal(env, items: newItems, vaultKey: key)
        #expect(resealed.kdf == env.kdf)
        #expect(resealed.wrappedKey == env.wrappedKey)
        #expect(resealed.payload != env.payload)
        #expect(try VaultCrypto.openItems(resealed, vaultKey: key) == newItems)
    }

    @Test func rewrapChangesPassword() throws {
        let items = sampleItems()
        let key = VaultCrypto.newVaultKey()
        let env = try VaultCrypto.create(items: items, vaultKey: key, password: "master-pass", iterations: iters)
        let rewrapped = try VaultCrypto.rewrap(env, vaultKey: key, newPassword: "new-password", iterations: iters)
        #expect(throws: VaultError.wrongPassword) { try VaultCrypto.unwrapKey(rewrapped, password: "master-pass") }
        let k2 = try VaultCrypto.unwrapKey(rewrapped, password: "new-password")
        #expect(try VaultCrypto.openItems(rewrapped, vaultKey: k2) == items)
        #expect(rewrapped.kdf.salt != env.kdf.salt)
    }

    @Test func encodeDecodeRoundTrip() throws {
        let env = try VaultCrypto.create(items: sampleItems(), vaultKey: VaultCrypto.newVaultKey(), password: "master-pass", iterations: iters)
        #expect(try VaultCrypto.decode(VaultCrypto.encode(env)) == env)
    }

    @Test func decodeGarbageIsCorrupted() throws {
        #expect(throws: VaultError.corrupted) { try VaultCrypto.decode(Data("{".utf8)) }
        let env = try VaultCrypto.create(items: sampleItems(), vaultKey: VaultCrypto.newVaultKey(), password: "master-pass", iterations: iters)
        let data = try VaultCrypto.encode(env)
        #expect(throws: VaultError.corrupted) { try VaultCrypto.decode(data.prefix(data.count / 2)) }
    }

    @Test func decodeFutureVersion() throws {
        var env = try VaultCrypto.create(items: [], vaultKey: VaultCrypto.newVaultKey(), password: "master-pass", iterations: iters)
        env.version = 2
        let data = try VaultCrypto.encode(env)
        #expect(throws: VaultError.unsupportedVersion(2)) { try VaultCrypto.decode(data) }
    }

    @Test func tamperedPayloadIsCorrupted() throws {
        let key = VaultCrypto.newVaultKey()
        var env = try VaultCrypto.create(items: sampleItems(), vaultKey: key, password: "master-pass", iterations: iters)
        env.payload[env.payload.count - 1] ^= 0xFF
        #expect(throws: VaultError.corrupted) { try VaultCrypto.openItems(env, vaultKey: key) }
    }

    @Test func deriveKeyDeterministic() {
        let salt = Data(repeating: 1, count: 16)
        let a = VaultCrypto.deriveKey(password: "pw", salt: salt, iterations: iters)
        let b = VaultCrypto.deriveKey(password: "pw", salt: salt, iterations: iters)
        let c = VaultCrypto.deriveKey(password: "pw", salt: Data(repeating: 2, count: 16), iterations: iters)
        let bytes = { (k: SymmetricKey) in k.withUnsafeBytes { Data($0) } }
        #expect(bytes(a) == bytes(b))
        #expect(bytes(a) != bytes(c))
        #expect(bytes(a).count == 32)
    }
}

@Suite struct VaultKDFValidationTests {
    private func envelope(mutate: (inout VaultEnvelope) -> Void) throws -> Data {
        var env = try VaultCrypto.create(items: [], vaultKey: VaultCrypto.newVaultKey(), password: "master-pass", iterations: 1_000)
        mutate(&env)
        return try VaultCrypto.encode(env)
    }

    @Test(arguments: [0, -1, 20_000_001, Int(UInt32.max) + 1])
    func decodeRejectsBadIterations(_ iterations: Int) throws {
        let data = try envelope { $0.kdf.iterations = iterations }
        #expect(throws: VaultError.corrupted) { try VaultCrypto.decode(data) }
    }

    @Test func decodeRejectsEmptySaltAndUnknownAlgorithm() throws {
        #expect(throws: VaultError.corrupted) { try VaultCrypto.decode(try envelope { $0.kdf.salt = Data() }) }
        #expect(throws: VaultError.corrupted) { try VaultCrypto.decode(try envelope { $0.kdf.algorithm = "MD5" }) }
    }

    @Test func unwrapKeyRejectsBadKDFWithoutCrashing() throws {
        var env = try VaultCrypto.create(items: [], vaultKey: VaultCrypto.newVaultKey(), password: "master-pass", iterations: 1_000)
        env.kdf.iterations = 0
        #expect(throws: VaultError.corrupted) { try VaultCrypto.unwrapKey(env, password: "master-pass") }
    }
}
