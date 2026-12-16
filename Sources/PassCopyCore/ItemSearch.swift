import Foundation

/// Ranks items for the Quick Access panel and the management list.
public enum ItemSearch {
    public static func results(for query: String, in items: [Item]) -> [Item] {
        let q = normalize(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !q.isEmpty else { return items.sorted(by: recentThenAlphabetical) }
        return items
            .map { ($0, score($0, query: q)) }
            .filter { $0.1 > 0 }
            .sorted { lhs, rhs in
                lhs.1 != rhs.1 ? lhs.1 > rhs.1 : titleOrder(lhs.0, rhs.0)
            }
            .map(\.0)
    }

    static func score(_ item: Item, query q: String) -> Int {
        let title = normalize(item.title)
        if title.hasPrefix(q) { return 100 }
        let words = title.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        if words.contains(where: { $0.hasPrefix(q) }) { return 80 }
        if title.contains(q) { return 60 }
        if isSubsequence(q, of: title) { return 40 }
        if normalize(item.username).contains(q) || normalize(item.website).contains(q) { return 20 }
        return 0
    }

    private static func normalize(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    private static func isSubsequence(_ needle: String, of haystack: String) -> Bool {
        var it = haystack.makeIterator()
        return needle.allSatisfy { ch in
            while let next = it.next() { if next == ch { return true } }
            return false
        }
    }

    private static func titleOrder(_ a: Item, _ b: Item) -> Bool {
        a.title.localizedStandardCompare(b.title) == .orderedAscending
    }

    private static func recentThenAlphabetical(_ a: Item, _ b: Item) -> Bool {
        switch (a.lastUsedAt, b.lastUsedAt) {
        case let (x?, y?): return x != y ? x > y : titleOrder(a, b)
        case (.some, nil): return true
        case (nil, .some): return false
        case (nil, nil): return titleOrder(a, b)
        }
    }
}
