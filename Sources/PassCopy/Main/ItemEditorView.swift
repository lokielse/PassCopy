import PassCopyCore
import SwiftUI

/// Add/edit sheet. Title and password first; the rest optional.
struct ItemEditorView: View {
    @Environment(Session.self) private var session
    @Environment(\.dismiss) private var dismiss
    let item: Item?
    let onSaved: (Item) -> Void

    @State private var draft = ItemDraft()
    @State private var revealed = false
    @State private var showGenerator = false
    @State private var error: String?
    @FocusState private var focus: Field?

    enum Field { case title, password, username, website, notes }

    init(item: Item?, onSaved: @escaping (Item) -> Void) {
        self.item = item
        self.onSaved = onSaved
        _draft = State(initialValue: item.map(ItemDraft.init) ?? ItemDraft())
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AvatarView(title: draft.title.isEmpty ? "?" : draft.title, size: 40)
                TextField("Title", text: $draft.title)
                    .textFieldStyle(.plain)
                    .font(.system(size: 20, weight: .semibold))
                    .focused($focus, equals: .title)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)

            VStack(spacing: 0) {
                EditorRow(label: "password") {
                    HStack(spacing: 6) {
                        Group {
                            if revealed {
                                TextField("Required", text: $draft.password)
                                    .font(.system(size: 13.5, design: .monospaced))
                            } else {
                                SecureField("Required", text: $draft.password)
                            }
                        }
                        .textFieldStyle(.plain)
                        .focused($focus, equals: .password)
                        Button { revealed.toggle() } label: {
                            Image(systemName: revealed ? "eye.slash" : "eye").foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain).help(revealed ? "Conceal" : "Reveal")
                        Button { showGenerator = true } label: {
                            Image(systemName: "wand.and.stars").foregroundStyle(Theme.accent)
                        }
                        .buttonStyle(.plain).help("Generate Password")
                        .popover(isPresented: $showGenerator, arrowEdge: .trailing) {
                            PasswordGeneratorView { generated in
                                draft.password = generated
                                revealed = true
                                showGenerator = false
                            }
                        }
                    }
                }
                Divider().padding(.leading, 16)
                EditorRow(label: "username") {
                    TextField("Optional", text: $draft.username).textFieldStyle(.plain).focused($focus, equals: .username)
                }
                Divider().padding(.leading, 16)
                EditorRow(label: "website") {
                    TextField("Optional", text: $draft.website).textFieldStyle(.plain).focused($focus, equals: .website)
                }
            }
            .cardBackground()
            .padding(.horizontal, 20)

            VStack(alignment: .leading, spacing: 4) {
                Text("notes").font(.system(size: 11)).foregroundStyle(.secondary)
                TextEditor(text: $draft.notes)
                    .font(.system(size: 13))
                    .scrollContentBackground(.hidden)
                    .frame(height: 64)
                    .padding(.leading, -5) // TextEditor's built-in line-fragment inset
                    .focused($focus, equals: .notes)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .cardBackground()
            .padding(.horizontal, 20)
            .padding(.top, 12)

            if let error {
                Text(error).font(.system(size: 11.5)).foregroundStyle(.red).padding(.top, 8)
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .controlSize(.large)
                Button(item == nil ? "Save" : "Save") { save() }
                    .keyboardShortcut("s", modifiers: .command)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(!draft.isValid)
            }
            .padding(20)
        }
        .frame(width: 480)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear { focus = item == nil ? .title : .password }
        .onSubmit { if focus != .notes, draft.isValid { save() } }
    }

    private func save() {
        guard draft.isValid else { return }
        do {
            if var existing = item {
                existing.title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
                existing.password = draft.password
                existing.username = draft.username.trimmingCharacters(in: .whitespacesAndNewlines)
                existing.website = draft.website.trimmingCharacters(in: .whitespacesAndNewlines)
                existing.notes = draft.notes
                try session.update(existing)
                onSaved(existing)
            } else {
                var clean = draft
                clean.title = clean.title.trimmingCharacters(in: .whitespacesAndNewlines)
                clean.username = clean.username.trimmingCharacters(in: .whitespacesAndNewlines)
                clean.website = clean.website.trimmingCharacters(in: .whitespacesAndNewlines)
                onSaved(try session.add(clean))
            }
            dismiss()
        } catch {
            self.error = "Couldn't save: \(error.localizedDescription)"
        }
    }
}

private struct EditorRow<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 11)).foregroundStyle(.secondary)
            content.font(.system(size: 13.5))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
