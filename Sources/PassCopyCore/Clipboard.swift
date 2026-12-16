import AppKit

public protocol Pasteboard: AnyObject {
    var changeCount: Int { get }
    /// Writes a secret and returns the resulting change count.
    @discardableResult func writeSecret(_ value: String) -> Int
    func clear()
}

/// `NSPasteboard` writer that keeps secrets on this Mac (no Universal Clipboard) and
/// marks them so clipboard-history tools skip them.
public final class SystemPasteboard: Pasteboard {
    static let concealedType = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
    static let transientType = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

    private let pasteboard: NSPasteboard

    public init(_ pasteboard: NSPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    public var changeCount: Int { pasteboard.changeCount }

    @discardableResult
    public func writeSecret(_ value: String) -> Int {
        pasteboard.prepareForNewContents(with: .currentHostOnly)
        pasteboard.setString(value, forType: .string)
        pasteboard.setData(Data(), forType: Self.concealedType)
        pasteboard.setData(Data(), forType: Self.transientType)
        return pasteboard.changeCount
    }

    public func clear() {
        pasteboard.clearContents()
    }
}

/// Copies secrets and clears them after a delay, unless the clipboard changed meanwhile.
@MainActor
public final class ClipboardManager {
    public static let defaultClearAfter: Duration = .seconds(30)

    private let pasteboard: Pasteboard
    private let clearAfter: Duration
    private let sleep: @Sendable (Duration) async -> Void

    public init(pasteboard: Pasteboard, clearAfter: Duration = ClipboardManager.defaultClearAfter,
                sleep: @escaping @Sendable (Duration) async -> Void = { try? await Task.sleep(for: $0) }) {
        self.pasteboard = pasteboard
        self.clearAfter = clearAfter
        self.sleep = sleep
    }

    @discardableResult
    public func copy(_ value: String) -> Task<Void, Never> {
        let written = pasteboard.writeSecret(value)
        let delay = clearAfter
        let sleep = self.sleep
        return Task { @MainActor [pasteboard] in
            await sleep(delay)
            if pasteboard.changeCount == written { pasteboard.clear() }
        }
    }
}
