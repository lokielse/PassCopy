import Foundation
@testable import PassCopyCore

struct FakeKeychainError: Error {}

final class FakeKeyStore: VaultKeyStore, @unchecked Sendable {
    var stored: Data?
    var failSaves = false
    var hasKey: Bool { stored != nil }
    func save(_ key: Data) throws {
        if failSaves { throw FakeKeychainError() }
        stored = key
    }
    func load() throws -> Data? { stored }
    func delete() throws { stored = nil }
}

final class FakeBiometrics: BiometricAuthenticating, @unchecked Sendable {
    var isAvailable: Bool
    var shouldSucceed: Bool
    private(set) var prompts = 0
    /// Runs while the (fake) Touch ID prompt is up.
    var duringPrompt: (@MainActor () -> Void)?
    init(isAvailable: Bool = true, shouldSucceed: Bool = true) {
        self.isAvailable = isAvailable
        self.shouldSucceed = shouldSucceed
    }
    func authenticate(reason: String) async throws {
        prompts += 1
        if let duringPrompt { await duringPrompt() }
        if !shouldSucceed { throw CancellationError() }
    }
}

func makeTempDir() -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("PassCopyTests-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}
final class FakePasteboard: Pasteboard, @unchecked Sendable {
    var changeCount = 0
    var contents: String?
    func writeSecret(_ value: String) -> Int {
        contents = value
        changeCount += 1
        return changeCount
    }
    func clear() {
        contents = nil
        changeCount += 1
    }
}

