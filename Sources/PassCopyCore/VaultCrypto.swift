import CommonCrypto
import CryptoKit
import Foundation
import Security

public enum VaultError: Error, Equatable {
    case wrongPassword
    case corrupted
    case unsupportedVersion(Int)
    case passwordTooShort
    case noVault
    case locked
    case biometricsUnavailable
    case biometricKeyInvalid
}

public struct KDFParams: Codable, Equatable, Sendable {
    public var algorithm: String
    public var iterations: Int
    public var salt: Data
}

/// On-disk representation of a vault. `wrappedKey` is the vault key sealed with the
/// password-derived key; `payload` is the item list sealed with the vault key.
public struct VaultEnvelope: Codable, Equatable, Sendable {
    public var version: Int
    public var kdf: KDFParams
    public var wrappedKey: Data
    public var payload: Data
}

public enum VaultCrypto {
    public static let currentVersion = 1
    public static let defaultIterations = 600_000
    static let kdfAlgorithm = "PBKDF2-HMAC-SHA256"
    static let saltLength = 16
    /// Upper bound for iterations read from a file; guards against traps and multi-minute hangs.
    static let maxIterations = 20_000_000

    /// Rejects KDF parameters that would trap or hang key derivation.
    static func validate(_ kdf: KDFParams) throws {
        guard kdf.algorithm == kdfAlgorithm,
              (1...maxIterations).contains(kdf.iterations),
              !kdf.salt.isEmpty
        else { throw VaultError.corrupted }
    }

    public static func newVaultKey() -> SymmetricKey {
        SymmetricKey(size: .bits256)
    }

    public static func deriveKey(password: String, salt: Data, iterations: Int) -> SymmetricKey {
        let passwordBytes = Array(password.utf8)
        var derived = [UInt8](repeating: 0, count: 32)
        let status = salt.withUnsafeBytes { saltPtr in
            passwordBytes.withUnsafeBufferPointer { pwPtr in
                CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2),
                    pwPtr.baseAddress.map { UnsafeRawPointer($0).assumingMemoryBound(to: CChar.self) },
                    pwPtr.count,
                    saltPtr.bindMemory(to: UInt8.self).baseAddress,
                    salt.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                    UInt32(iterations),
                    &derived,
                    derived.count
                )
            }
        }
        precondition(status == kCCSuccess, "PBKDF2 failed with status \(status)")
        defer { derived.withUnsafeMutableBytes { memset_s($0.baseAddress, $0.count, 0, $0.count) } }
        return SymmetricKey(data: derived)
    }

    public static func create(items: [Item], vaultKey: SymmetricKey, password: String, iterations: Int) throws -> VaultEnvelope {
        let (kdf, wrapped) = try wrap(vaultKey: vaultKey, password: password, iterations: iterations)
        return VaultEnvelope(version: currentVersion, kdf: kdf, wrappedKey: wrapped, payload: try sealItems(items, vaultKey: vaultKey))
    }

    public static func unwrapKey(_ envelope: VaultEnvelope, password: String) throws -> SymmetricKey {
        try validate(envelope.kdf)
        let kek = deriveKey(password: password, salt: envelope.kdf.salt, iterations: envelope.kdf.iterations)
        do {
            let box = try AES.GCM.SealedBox(combined: envelope.wrappedKey)
            let raw = try AES.GCM.open(box, using: kek)
            return SymmetricKey(data: raw)
        } catch {
            throw VaultError.wrongPassword
        }
    }

    public static func openItems(_ envelope: VaultEnvelope, vaultKey: SymmetricKey) throws -> [Item] {
        do {
            let box = try AES.GCM.SealedBox(combined: envelope.payload)
            let json = try AES.GCM.open(box, using: vaultKey)
            return try jsonDecoder().decode([Item].self, from: json)
        } catch {
            throw VaultError.corrupted
        }
    }

    public static func reseal(_ envelope: VaultEnvelope, items: [Item], vaultKey: SymmetricKey) throws -> VaultEnvelope {
        var copy = envelope
        copy.payload = try sealItems(items, vaultKey: vaultKey)
        return copy
    }

    public static func rewrap(_ envelope: VaultEnvelope, vaultKey: SymmetricKey, newPassword: String, iterations: Int) throws -> VaultEnvelope {
        var copy = envelope
        let (kdf, wrapped) = try wrap(vaultKey: vaultKey, password: newPassword, iterations: iterations)
        copy.kdf = kdf
        copy.wrappedKey = wrapped
        return copy
    }

    public static func encode(_ envelope: VaultEnvelope) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(envelope)
    }

    public static func decode(_ data: Data) throws -> VaultEnvelope {
        struct VersionProbe: Decodable { var version: Int }
        guard let probe = try? JSONDecoder().decode(VersionProbe.self, from: data) else {
            throw VaultError.corrupted
        }
        guard probe.version <= currentVersion else { throw VaultError.unsupportedVersion(probe.version) }
        guard let envelope = try? JSONDecoder().decode(VaultEnvelope.self, from: data) else {
            throw VaultError.corrupted
        }
        try validate(envelope.kdf)
        return envelope
    }

    // MARK: - Private

    private static func wrap(vaultKey: SymmetricKey, password: String, iterations: Int) throws -> (KDFParams, Data) {
        let salt = randomBytes(saltLength)
        let kek = deriveKey(password: password, salt: salt, iterations: iterations)
        let raw = vaultKey.withUnsafeBytes { Data($0) }
        let sealed = try AES.GCM.seal(raw, using: kek)
        guard let combined = sealed.combined else { throw VaultError.corrupted }
        return (KDFParams(algorithm: kdfAlgorithm, iterations: iterations, salt: salt), combined)
    }

    private static func sealItems(_ items: [Item], vaultKey: SymmetricKey) throws -> Data {
        let json = try jsonEncoder().encode(items)
        guard let combined = try AES.GCM.seal(json, using: vaultKey).combined else { throw VaultError.corrupted }
        return combined
    }

    static func randomBytes(_ count: Int) -> Data {
        var bytes = [UInt8](repeating: 0, count: count)
        let status = SecRandomCopyBytes(kSecRandomDefault, count, &bytes)
        precondition(status == errSecSuccess, "SecRandomCopyBytes failed")
        return Data(bytes)
    }

    // Dates use the default (seconds since reference date, as Double): lossless round-trip.
    private static func jsonEncoder() -> JSONEncoder { JSONEncoder() }
    private static func jsonDecoder() -> JSONDecoder { JSONDecoder() }
}
