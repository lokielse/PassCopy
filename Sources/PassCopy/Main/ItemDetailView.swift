import PassCopyCore
import SwiftUI

struct ItemDetailView: View {
    @Environment(AppServices.self) private var services
    let item: Item
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var revealed = false
    @State private var copiedField: String?
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                fieldsCard.padding(.top, 22)
                if !item.notes.isEmpty { notesCard.padding(.top, 14) }
                footer.padding(.top, 18)
            }
            .padding(.horizontal, 28)
            .padding(.top, 28)
            .padding(.bottom, 24)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .confirmationDialog("Delete “\(item.title)”?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This item will be permanently removed from your vault.")
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            AvatarView(title: item.title, size: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.system(size: 22, weight: .semibold))
                    .lineLimit(2)
                    .textSelection(.enabled)
                Text(item.website.isEmpty ? "Password" : item.website)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Button("Edit", action: onEdit)
                .controlSize(.large)
                .help("Edit (⌘E)")
        }
    }

    private var fieldsCard: some View {
        VStack(spacing: 0) {
            if !item.username.isEmpty {
                FieldRow(label: "username", copied: copiedField == "username", onCopy: { copy(item.username, field: "username") }) {
                    Text(item.username).font(.system(size: 13.5)).textSelection(.enabled)
                }
                Divider().padding(.leading, 16)
            }
            FieldRow(label: "password", copied: copiedField == "password", onCopy: { copy(item.password, field: "password") }) {
                HStack {
                    PasswordText(item.password, revealed: revealed)
                    Spacer(minLength: 8)
                    Button { revealed.toggle() } label: {
                        Image(systemName: revealed ? "eye.slash" : "eye")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 22)
                    }
                    .buttonStyle(.plain)
                    .help(revealed ? "Conceal" : "Reveal")
                }
            }
            if !item.website.isEmpty {
                Divider().padding(.leading, 16)
                FieldRow(label: "website", copied: copiedField == "website", onCopy: { copy(item.website, field: "website", recordUse: false) }) {
                    Text(item.website).font(.system(size: 13.5)).foregroundStyle(Theme.accent).lineLimit(1).truncationMode(.middle)
                }
            }
        }
        .cardBackground()
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("notes").font(.system(size: 11)).foregroundStyle(.secondary)
            Text(item.notes)
                .font(.system(size: 13))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .cardBackground()
    }

    private var footer: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Modified \(item.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                Text("Created \(item.createdAt.formatted(date: .abbreviated, time: .shortened))")
            }
            .font(.system(size: 11))
            .foregroundStyle(.tertiary)
            Spacer()
            Button(role: .destructive) { confirmDelete = true } label: {
                Label("Delete", systemImage: "trash").font(.system(size: 12))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.red.opacity(0.85))
        }
    }

    private func copy(_ value: String, field: String, recordUse: Bool = true) {
        services.copy(value, from: recordUse ? item.id : nil)
        withAnimation(.easeOut(duration: 0.12)) { copiedField = field }
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation(.easeOut(duration: 0.2)) { if copiedField == field { copiedField = nil } }
        }
    }
}

/// A labeled field; the whole row copies on click, with a hover affordance.
private struct FieldRow<Content: View>: View {
    let label: String
    let copied: Bool
    let onCopy: () -> Void
    @ViewBuilder let content: Content
    @State private var hovering = false

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(label).font(.system(size: 11)).foregroundStyle(copied ? Theme.accent : .secondary)
                content
            }
            Spacer(minLength: 8)
            if copied {
                Label("Copied", systemImage: "checkmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(Theme.accent))
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            } else if hovering {
                Text("Copy")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(Theme.accent.opacity(0.12)))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(hovering ? Color.primary.opacity(0.035) : .clear)
        .contentShape(Rectangle())
        .onTapGesture(perform: onCopy)
        .onHover { hovering = $0 }
    }
}

extension View {
    func cardBackground() -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }
}
