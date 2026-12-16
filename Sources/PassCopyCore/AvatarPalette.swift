import Foundation

/// Deterministic avatar letter + color index for an item title.
public enum AvatarPalette {
    /// FNV-1a over UTF-8 — stable across launches (unlike `hashValue`).
    public static func index(for title: String, count: Int) -> Int {
        var hash: UInt32 = 0x811C9DC5
        for byte in title.utf8 {
            hash ^= UInt32(byte)
            hash = hash &* 0x0100_0193
        }
        return Int(hash % UInt32(count))
    }

    public static func initial(for title: String) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.first.map { String($0).uppercased() } ?? "?"
    }
}
