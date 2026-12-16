import PassCopyCore
import SwiftUI

struct QuickAccessView: View {
    /// Transparent margin around the card so the SwiftUI shadow isn't clipped by the panel.
    static let shadowInset: CGFloat = 28

    @Environment(Session.self) private var session
    @Bindable var model: QuickAccessModel
    var presentation: QuickAccessPresentation
    var onUnlocked: () -> Void
    var onSetUp: () -> Void

    @FocusState private var searchFocused: Bool
    @State private var hoveredID: Item.ID?

    var body: some View {
        VStack(spacing: 0) {
            card
                .scaleEffect(presentation.isPresented ? 1 : 0.97, anchor: .top)
                .opacity(presentation.isPresented ? 1 : 0)
            Spacer(minLength: 0)
        }
        .padding(Self.shadowInset)
        .frame(width: QuickAccessController.panelSize.width, height: QuickAccessController.panelSize.height, alignment: .top)
        .tint(Theme.accent)
    }

    private var card: some View {
        VStack(spacing: 0) {
            switch session.state {
            case .unlocked: unlockedContent
            case .locked: lockedContent
            case .noVault: noVaultContent
            }
        }
        .frame(width: Theme.Size.panelWidth)
        .background(VisualEffectBackground(material: .popover))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.panel, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.panel, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
        )
        .overlay { if let message = presentation.copiedMessage { CopiedHUD(message: message) } }
        .shadow(color: .black.opacity(0.28), radius: 22, y: 10)
        .shadow(color: .black.opacity(0.10), radius: 2, y: 1)
    }

    // MARK: - Unlocked

    private var unlockedContent: some View {
        VStack(spacing: 0) {
            searchBar
            Divider().opacity(0.6)
            if model.results.isEmpty {
                emptyResults
            } else {
                resultsList
            }
            Divider().opacity(0.6)
            footer
        }
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(.secondary)
            TextField("Search PassCopy", text: $model.query)
                .textFieldStyle(.plain)
                .font(.system(size: Theme.Size.searchFontSize))
                .frame(height: 30)
                .focused($searchFocused)
            AppGlyph(size: 22)
        }
        .padding(.horizontal, 18)
        .frame(height: 58)
        .onAppear { searchFocused = true }
        .onChange(of: presentation.showCount) { searchFocused = true }
    }

    private var resultsList: some View {
        let visibleRows = min(model.results.count, Theme.Size.maxVisibleRows)
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(Array(model.results.enumerated()), id: \.element.id) { index, item in
                        QuickAccessRow(item: item, isSelected: index == model.selectedIndex, isHovered: hoveredID == item.id)
                            .id(item.id)
                            .contentShape(Rectangle())
                            .onTapGesture { model.select(index: index) }
                            .onHover { inside in
                                if inside { hoveredID = item.id } else if hoveredID == item.id { hoveredID = nil }
                            }
                    }
                }
                .padding(6)
            }
            .scrollIndicators(.never)
            .frame(height: CGFloat(visibleRows) * (Theme.Size.rowHeight + 2) + 10)
            .onChange(of: model.selectedIndex) { _, index in
                guard let index, model.results.indices.contains(index) else { return }
                proxy.scrollTo(model.results[index].id)
            }
        }
    }

    private var emptyResults: some View {
        VStack(spacing: 6) {
            Image(systemName: session.items.isEmpty ? "key" : "magnifyingglass")
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(.tertiary)
            Text(session.items.isEmpty ? "Your vault is empty" : "No items match “\(model.query)”")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 110)
        .padding(.horizontal, 24)
    }

    private var footer: some View {
        HStack(spacing: 16) {
            KeycapLabel("⌘⇧C", label: "Copy password")
            KeycapLabel("⌘⇧U", label: "Copy username")
            Spacer()
            KeycapLabel("↑↓", label: "Navigate")
            KeycapLabel("esc", label: "Close")
        }
        .padding(.horizontal, 16)
        .frame(height: 34)
    }

    // MARK: - Locked / no vault

    private var lockedContent: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AppGlyph(size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("PassCopy is locked").font(.system(size: 15, weight: .semibold))
                    Text("Unlock to search your passwords.").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
            }
            UnlockForm(surface: .quickAccess, compact: true, onUnlocked: onUnlocked)
                .padding(.top, 16)
                .id(presentation.showCount) // fresh form (and Touch ID prompt) per open
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 8)
    }

    private var noVaultContent: some View {
        HStack(spacing: 12) {
            AppGlyph(size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text("Welcome to PassCopy").font(.system(size: 15, weight: .semibold))
                Text("Create a vault to start saving passwords.").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Set Up PassCopy", action: onSetUp)
                .buttonStyle(.borderedProminent)
        }
        .padding(20)
    }
}

private struct QuickAccessRow: View {
    let item: Item
    let isSelected: Bool
    let isHovered: Bool

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(title: item.title, size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? .white : .primary)
                    .lineLimit(1)
                if !item.username.isEmpty {
                    Text(item.username)
                        .font(.system(size: 12))
                        .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            Spacer(minLength: 8)
            if isSelected {
                Text("⌘⇧C")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Theme.Size.rowHeight)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous)
                .fill(isSelected ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Color.primary.opacity(isHovered ? 0.05 : 0)))
        )
    }
}

private struct CopiedHUD: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 18))
                .foregroundStyle(.green)
            Text(message).font(.system(size: 14, weight: .semibold))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
        .transition(.scale(scale: 0.9).combined(with: .opacity))
    }
}
