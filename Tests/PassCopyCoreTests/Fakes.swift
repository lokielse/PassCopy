import Foundation
@testable import PassCopyCore

final class FakeKeyStore: VaultKeyStore, @unchecked Sendable {
    var stored: Data?
    var hasKey: Bool { stored != nil }
    func save(_ key: Data) throws { stored = key }
    func load() throws -> Data? { stored }
    func delete() throws { stored = nil }
}

final class FakeBiometrics: BiometricAuthenticating, @unchecked Sendable {
    var isAvailable: Bool
    var shouldSucceed: Bool
    private(set) var prompts = 0
    init(isAvailable: Bool = true, shouldSucceed: Bool = true) {
        self.isAvailable = isAvailable
        self.shouldSucceed = shouldSucceed
    }
    func authenticate(reason: String) async throws {
        prompts += 1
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

