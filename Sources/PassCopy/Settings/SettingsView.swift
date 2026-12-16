import PassCopyCore
import SwiftUI

struct SettingsView: View {
    @Environment(Session.self) private var session
    @Environment(AppServices.self) private var services
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var sheet: SheetKind?
    @State private var importURL: URL?
    @State private var pendingImport: ImportPreviewBox?
    @State private var message: String?

    enum SheetKind: Identifiable {
        case enableTouchID, disableTouchID, changePassword, importPassword
        var id: Self { self }
    }

    struct ImportPreviewBox: Identifiable {
        let id = UUID()
        let preview: ImportPreview
    }

    private var unlocked: Bool { session.state == .unlocked }

    var body: some View {
        Form {
            Section("General") {
                Toggle("Launch PassCopy at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in
                        do { try LaunchAtLogin.set(on) } catch {
                            message = "Couldn't change the login item: \(error.localizedDescription)"
                            launchAtLogin = LaunchAtLogin.isEnabled
                        }
                    }
                LabeledContent("Quick Access shortcut") {
                    KeycapLabel("⌘⇧P", label: "")
                }
            }

            Section {
                Toggle("Unlock with Touch ID", isOn: Binding(
                    get: { session.isBiometricUnlockEnabled },
                    set: { sheet = $0 ? .enableTouchID : .disableTouchID }))
                    .disabled(!unlocked || !session.isBiometricsAvailable)
                Button("Change Master Password…") { sheet = .changePassword }
                    .disabled(!unlocked)
            } header: {
                Text("Security")
            } footer: {
                if !session.isBiometricsAvailable {
                    Text("Touch ID isn't available on this Mac.").foregroundStyle(.secondary)
                }
            }

            Section {
                HStack {
                    Button("Export Vault…", action: exportVault)
                    Button("Import Vault…", action: chooseImport)
                }
                .disabled(!unlocked)
            } header: {
                Text("Vault")
            } footer: {
                Text("Exports are encrypted with your master password. Importing replaces all current items.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !unlocked {
                Text("Unlock PassCopy to change security and vault settings.")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }
            if let message {
                Text(message).font(.system(size: 12)).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onChange(of: session.state) { _, state in
            // Locking discards any decrypted import preview and closes vault sheets.
            if state != .unlocked {
                pendingImport = nil
                sheet = nil
            }
        }
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .sheet(item: $sheet) { kind in
            switch kind {
            case .enableTouchID, .disableTouchID:
                PasswordPromptSheet(
                    title: kind == .enableTouchID ? "Turn on Touch ID" : "Turn off Touch ID",
                    message: "Enter your master password to continue."
                ) { password in
                    try session.setBiometricUnlock(enabled: kind == .enableTouchID, masterPassword: password)
                }
            case .changePassword:
                ChangePasswordSheet()
            case .importPassword:
                PasswordPromptSheet(
                    title: "Import “\(importURL?.lastPathComponent ?? "")”",
                    message: "Enter the master password of the vault you're importing."
                ) { password in
                    guard let importURL else { return }
                    let preview = try session.previewImport(from: importURL, password: password)
                    Task { @MainActor in pendingImport = ImportPreviewBox(preview: preview) }
                }
            }
        }
        .alert(item: $pendingImport) { box in
            Alert(
                title: Text("Replace your vault?"),
                message: Text("Replace your \(box.preview.currentCount) items with \(box.preview.importedCount) items from this file? The imported vault's master password will become your master password."),
                primaryButton: .destructive(Text("Replace")) {
                    do {
                        try session.commitImport(box.preview)
                        message = "Imported \(box.preview.importedCount) items."
                    } catch {
                        message = "Import failed: \(error.localizedDescription)"
                    }
                },
                secondaryButton: .cancel())
        }
    }

    private func exportVault() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.passcopyVault]
        panel.nameFieldStringValue = "PassCopy-\(Date().formatted(.iso8601.year().month().day())).passcopy"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try session.exportVault(to: url)
            message = "Exported to \(url.lastPathComponent)."
        } catch {
            message = "Export failed: \(error.localizedDescription)"
        }
    }

    private func chooseImport() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.passcopyVault]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        importURL = url
        sheet = .importPassword
    }
}

/// Generic "enter master password" sheet. `action` throws VaultError to show an error.
struct PasswordPromptSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let message: String
    let action: (String) throws -> Void

    @State private var password = ""
    @State private var error: String?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.system(size: 15, weight: .semibold))
            Text(message).font(.system(size: 12.5)).foregroundStyle(.secondary)
            SecureField("Master Password", text: $password)
                .fieldChrome(isError: error != nil)
                .focused($focused)
                .onSubmit(submit)
            Text(error ?? " ").font(.system(size: 11.5)).foregroundStyle(.red)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Continue", action: submit)
                    .keyboardShortcut(.defaultAction)
                    .disabled(password.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 360)
        .onAppear { focused = true }
    }

    private func submit() {
        do {
            try action(password)
            dismiss()
        } catch VaultError.wrongPassword {
            error = "Incorrect master password."
            password = ""
        } catch {
            self.error = "Something went wrong: \(error.localizedDescription)"
        }
    }
}

struct ChangePasswordSheet: View {
    @Environment(Session.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var new = ""
    @State private var confirm = ""
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Change Master Password").font(.system(size: 15, weight: .semibold))
            SecureField("Current master password", text: $current).fieldChrome()
            SecureField("New master password (at least 8 characters)", text: $new).fieldChrome()
            SecureField("Confirm new master password", text: $confirm).fieldChrome(isError: !confirm.isEmpty && confirm != new)
                .onSubmit(submit)
            Text(error ?? " ").font(.system(size: 11.5)).foregroundStyle(.red)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Change Password", action: submit)
                    .keyboardShortcut(.defaultAction)
                    .disabled(current.isEmpty || new.isEmpty || confirm.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 380)
    }

    private func submit() {
        guard new == confirm else { error = "New passwords don't match."; return }
        do {
            try session.changeMasterPassword(current: current, new: new)
            dismiss()
        } catch VaultError.wrongPassword {
            error = "Current master password is incorrect."
        } catch VaultError.passwordTooShort {
            error = "Use at least \(Session.minimumPasswordLength) characters."
        } catch {
            self.error = "Couldn't change password: \(error.localizedDescription)"
        }
    }
}
