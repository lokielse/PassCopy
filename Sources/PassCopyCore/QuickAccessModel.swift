import Foundation
import Observation

/// Search + selection state for the Quick Access panel.
@MainActor @Observable
public final class QuickAccessModel {
    public var query: String = "" {
        didSet { if query != oldValue { refresh() } }
    }
    public private(set) var results: [Item] = []
    public private(set) var selectedIndex: Int?

    @ObservationIgnored private let session: Session
    @ObservationIgnored private let clipboard: ClipboardManager

    public init(session: Session, clipboard: ClipboardManager) {
        self.session = session
        self.clipboard = clipboard
    }

    public var selectedItem: Item? {
        selectedIndex.flatMap { results.indices.contains($0) ? results[$0] : nil }
    }

    public func reset() {
        if query.isEmpty { refresh() } else { query = "" }
    }

    /// Re-runs the search against the session's current items and selects the first result.
    public func refresh() {
        results = ItemSearch.results(for: query, in: session.items)
        selectedIndex = results.isEmpty ? nil : 0
    }

    /// Drops all decrypted results (call on lock/hide).
    public func clear() {
        if !query.isEmpty { query = "" }
        results = []
        selectedIndex = nil
    }

    public func moveUp() {
        guard let i = selectedIndex else { return }
        selectedIndex = max(i - 1, 0)
    }

    public func moveDown() {
        guard let i = selectedIndex else { return }
        selectedIndex = min(i + 1, results.count - 1)
    }

    public func select(index: Int) {
        guard results.indices.contains(index) else { return }
        selectedIndex = index
    }

    /// Returns true when something was copied (the panel should then close).
    @discardableResult
    public func perform(_ command: QuickAccessCommand) -> Bool {
        switch command {
        case .moveUp: moveUp(); return false
        case .moveDown: moveDown(); return false
        case .dismiss, .swallow: return false
        case .copyPassword: return copy(\.password)
        case .copyUsername: return copy(\.username)
        }
    }

    private func copy(_ field: KeyPath<Item, String>) -> Bool {
        guard let item = selectedItem, !item[keyPath: field].isEmpty else { return false }
        clipboard.copy(item[keyPath: field])
        try? session.markUsed(id: item.id)
        return true
    }
}
