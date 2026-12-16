import Foundation

/// A single password entry. Optional fields are stored as empty strings.
public struct Item: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var password: String
    public var username: String
    public var website: String
    public var notes: String
    public var createdAt: Date
    public var updatedAt: Date
    public var lastUsedAt: Date?

    public init(
        id: UUID = UUID(),
        title: String,
        password: String,
        username: String = "",
        website: String = "",
        notes: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        lastUsedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.password = password
        self.username = username
        self.website = website
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.lastUsedAt = lastUsedAt
    }
}

/// Editable fields of an item, used by the add/edit form.
public struct ItemDraft: Equatable, Sendable {
    public var title = ""
    public var password = ""
    public var username = ""
    public var website = ""
    public var notes = ""

    public init(title: String = "", password: String = "", username: String = "", website: String = "", notes: String = "") {
        self.title = title
        self.password = password
        self.username = username
        self.website = website
        self.notes = notes
    }

    public init(_ item: Item) {
        self.init(title: item.title, password: item.password, username: item.username, website: item.website, notes: item.notes)
    }

    /// Title and password are required; everything else is optional.
    public var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
