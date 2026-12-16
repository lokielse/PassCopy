import Foundation
import Testing
@testable import PassCopyCore

@Suite struct VaultFileTests {
    private func envelope(_ items: [Item]) throws -> VaultEnvelope {
        try VaultCrypto.create(items: items, vaultKey: VaultCrypto.newVaultKey(), password: "password", iterations: 1_000)
    }

    @Test func writeCreatesDirectoryAndReadsBack() throws {
        let url = makeTempDir().appendingPathComponent("nested/dir/vault.passcopy")
        let file = VaultFile(url: url)
        #expect(!file.exists)
        let env = try envelope([Item(title: "A", password: "a")])
        try file.write(env)
        #expect(file.exists)
        #expect(try file.read() == env)
    }

    @Test func writeIsReplacingNotAppending() throws {
        let file = VaultFile(url: makeTempDir().appendingPathComponent("vault.passcopy"))
        try file.write(try envelope([Item(title: "A", password: "a")]))
        let second = try envelope([Item(title: "B", password: "b")])
        try file.write(second)
        #expect(try file.read() == second)
    }

    @Test func filePermissionsAre0600() throws {
        let file = VaultFile(url: makeTempDir().appendingPathComponent("vault.passcopy"))
        try file.write(try envelope([]))
        let attrs = try FileManager.default.attributesOfItem(atPath: file.url.path)
        #expect((attrs[.posixPermissions] as? NSNumber)?.intValue == 0o600)
    }

    @Test func defaultURLIsInApplicationSupport() {
        #expect(VaultFile.defaultURL.path.hasSuffix("Library/Application Support/PassCopy/vault.passcopy"))
    }
}
