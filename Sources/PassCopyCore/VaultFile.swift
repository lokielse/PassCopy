import Foundation

/// Reads and atomically writes the encrypted vault envelope.
public struct VaultFile: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public static var defaultURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/PassCopy", isDirectory: true)
            .appendingPathComponent("vault.passcopy")
    }

    public var exists: Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    public func read() throws -> VaultEnvelope {
        try VaultCrypto.decode(try readData())
    }

    public func readData() throws -> Data {
        try Data(contentsOf: url)
    }

    public func write(_ envelope: VaultEnvelope) throws {
        try Self.write(VaultCrypto.encode(envelope), to: url)
    }

    /// Atomic write (temp file + rename) with owner-only permissions.
    static func write(_ data: Data, to url: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
                               attributes: [.posixPermissions: 0o700])
        try data.write(to: url, options: [.atomic])
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
