import PassCopyCore
import SwiftUI

struct VaultView: View {
    @Environment(Session.self) private var session
    @State private var query = ""
    @State private var selection: Item.ID?
    @State private var editor: EditorTarget?
    @FocusState private var searchFocused: Bool

    enum EditorTarget: Identifiable {
        case new
        case edit(Item)
        var id: String {
            switch self {
            case .new: "new"
            case let .edit(item): item.id.uuidString
            }
        }
    }

    private var results: [Item] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        // Management list: alphabetical when not searching; ranked when searching.
        return trimmed.isEmpty
            ? session.items.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
            : ItemSearch.results(for: trimmed, in: session.items)
    }

    private var selectedItem: Item? {
        selection.flatMap { id in session.items.first { $0.id == id } }
    }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 360)
        } detail: {
            detail
        }
        .sheet(item: $editor) { target in
            switch target {
            case .new:
                ItemEditorView(item: nil) { saved in selection = saved.id }
            case let .edit(item):
                ItemEditorView(item: item) { saved in selection = saved.id }
            }
        }
        .onAppear {
            if selection == nil { selection = results.first?.id }
        }
        .background {
            // Keyboard shortcuts without visible buttons.
            Group {
                Button("") { editor = .new }.keyboardShortcut("n", modifiers: .command)
                Button("") { searchFocused = true }.keyboardShortcut("f", modifiers: .command)
                Button("") { if let item = selectedItem { editor = .edit(item) } }
                    .keyboardShortcut("e", modifiers: .command)
            }
            .opacity(0)
            .allowsHitTesting(false)
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary).font(.system(size: 12))
                    TextField("Search", text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13))
                        .focused($searchFocused)
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                        }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .frame(height: 28)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.06)))

                Button { editor = .new } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Theme.accent))
                }
                .buttonStyle(.plain)
                .help("New Item (⌘N)")
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 8)

            if results.isEmpty {
                VStack(spacing: 6) {
                    Spacer()
                    Text(session.items.isEmpty ? "No items" : "No matches")
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                List(selection: $selection) {
                    Section {
                        ForEach(results) { item in
                            ItemRow(item: item).tag(item.id)
                        }
                    } header: {
                        Text("\(results.count) \(results.count == 1 ? "item" : "items")")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .listStyle(.sidebar)
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        if session.items.isEmpty {
            EmptyVaultView { editor = .new }
        } else if let item = selectedItem {
            ItemDetailView(item: item, onEdit: { editor = .edit(item) }, onDelete: { delete(item) })
                .id(item.id)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "key.viewfinder").font(.system(size: 36, weight: .light)).foregroundStyle(.tertiary)
                Text("Select an item").font(.system(size: 13)).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func delete(_ item: Item) {
        let index = results.firstIndex { $0.id == item.id }
        try? session.delete(id: item.id)
        let remaining = results
        if let index, !remaining.isEmpty {
            selection = remaining[min(index, remaining.count - 1)].id
        } else {
            selection = nil
        }
    }
}

struct ItemRow: View {
    let item: Item

    var body: some View {
        HStack(spacing: 10) {
            AvatarView(title: item.title, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
                if !item.username.isEmpty {
                    Text(item.username)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
        }
        .padding(.vertical, 3)
    }
}

struct EmptyVaultView: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.accent.opacity(0.10))
                    .frame(width: 88, height: 88)
                Image(systemName: "key.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(Theme.accent)
                    .rotationEffect(.degrees(-45))
            }
            Text("No passwords yet")
                .font(.system(size: 20, weight: .semibold))
                .padding(.top, 20)
            Text("Add your first password, then press ⌘⇧P anywhere to find it.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .padding(.top, 6)
            Button(action: onAdd) {
                Label("Add Password", systemImage: "plus")
            }
            .buttonStyle(PrimaryButtonStyle())
            .frame(width: 180)
            .padding(.top, 22)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
