import AppKit
import Observation
import PassCopyCore

/// Shared app objects and navigation actions, injected into SwiftUI via `.environment`.
@MainActor @Observable
final class AppServices {
    let session: Session
    @ObservationIgnored let clipboard: ClipboardManager
    let biometricGate = BiometricPromptGate()
    @ObservationIgnored var openMainWindow: () -> Void = {}
    @ObservationIgnored var openSettings: () -> Void = {}

    init(session: Session, clipboard: ClipboardManager) {
        self.session = session
        self.clipboard = clipboard
    }

    /// Copies a secret (auto-clears after 30 s) and records the item as recently used.
    func copy(_ value: String, from itemID: Item.ID?) {
        guard !value.isEmpty else { return }
        clipboard.copy(value)
        if let itemID { try? session.markUsed(id: itemID) }
    }
}
