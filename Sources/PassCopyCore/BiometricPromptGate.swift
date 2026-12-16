import Observation

/// Decides when an unlock form may start Touch ID on its own: only right after the user
/// explicitly opened that surface (never because the vault locked while it was on screen).
@MainActor @Observable
public final class BiometricPromptGate {
    public enum Surface: Hashable, Sendable { case mainWindow, quickAccess }

    public private(set) var pending: Set<Surface> = []

    public init() {}

    public func request(_ surface: Surface) {
        pending.insert(surface)
    }

    /// Returns true once per request.
    public func consume(_ surface: Surface) -> Bool {
        pending.remove(surface) != nil
    }
}
