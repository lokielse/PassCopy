import Foundation
import LocalAuthentication

public protocol BiometricAuthenticating: AnyObject, Sendable {
    var isAvailable: Bool { get }
    /// Throws when the user cancels or authentication fails.
    func authenticate(reason: String) async throws
}

public final class LABiometricAuth: BiometricAuthenticating {
    public init() {}

    public var isAvailable: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    public func authenticate(reason: String) async throws {
        let context = LAContext()
        context.localizedFallbackTitle = "Use Master Password"
        _ = try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)
    }
}
