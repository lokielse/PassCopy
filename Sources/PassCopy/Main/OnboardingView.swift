import PassCopyCore
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let passcopyVault = UTType(filenameExtension: "passcopy") ?? .data
}

struct OnboardingView: View {
    enum Step { case choose, create, importVault }

    @Environment(Session.self) private var session
    @State private var step: Step = .choose

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            AppGlyph(size: 72)
            Group {
                switch step {
                case .choose: ChooseStep(step: $step)
                case .create: CreateVaultStep(step: $step)
                case .importVault: ImportVaultStep(step: $step)
                }
            }
            .transition(.opacity.combined(with: .move(edge: .trailing)))
            Spacer()
            Spacer()
        }
        .animation(.easeOut(duration: 0.18), value: step)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(VisualEffectBackground(material: .underWindowBackground).ignoresSafeArea())
    }
}

private struct ChooseStep: View {
    @Binding var step: OnboardingView.Step

    var body: some View {
        VStack(spacing: 0) {
            Text("Welcome to PassCopy")
                .font(.system(size: 24, weight: .semibold))
                .padding(.top, 20)
            Text("Your passwords, one shortcut away.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .padding(.top, 6)
            HStack(spacing: 14) {
                ChoiceCard(symbol: "plus.square.fill", title: "Create a new vault",
                           subtitle: "Start fresh with a master password.") { step = .create }
                ChoiceCard(symbol: "square.and.arrow.down.fill", title: "Import existing vault",
                           subtitle: "Restore from a .passcopy backup.") { step = .importVault }
            }
            .padding(.top, 28)
        }
    }
}

private struct ChoiceCard: View {
    let symbol: String
    let title: String
    let subtitle: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 22))
                    .foregroundStyle(Theme.accent)
                Spacer(minLength: 0)
                Text(title).font(.system(size: 14, weight: .semibold))
                Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
            }
            .padding(16)
            .frame(width: 210, height: 130, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(hovering ? Theme.accent.opacity(0.8) : Color.primary.opacity(0.1), lineWidth: hovering ? 1.5 : 1)
            )
            .shadow(color: .black.opacity(hovering ? 0.10 : 0.04), radius: hovering ? 8 : 3, y: 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

private struct BackButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label("Back", systemImage: "chevron.left").font(.system(size: 12))
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .keyboardShortcut(.cancelAction)
    }
}

private struct TouchIDToggle: View {
    @Environment(Session.self) private var session
    @Binding var isOn: Bool

    var body: some View {
        if session.isBiometricsAvailable {
            Toggle(isOn: $isOn) {
                Label("Unlock with Touch ID", systemImage: "touchid")
                    .font(.system(size: 12.5))
            }
            .toggleStyle(.checkbox)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct CreateVaultStep: View {
    @Binding var step: OnboardingView.Step
    @Environment(Session.self) private var session
    @State private var password = ""
    @State private var confirm = ""
    @State private var useTouchID = true
    @State private var error: String?
    @State private var attempted = false
    @FocusState private var focus: Int?

    private var tooShort: Bool { password.count < Session.minimumPasswordLength }
    private var mismatch: Bool { !confirm.isEmpty && confirm != password }

    var body: some View {
        VStack(spacing: 0) {
            Text("Create your master password")
                .font(.system(size: 22, weight: .semibold))
                .padding(.top, 20)
            Text("It unlocks your vault. Make it long and memorable.")
                .font(.system(size: 13)).foregroundStyle(.secondary).padding(.top, 6)

            VStack(alignment: .leading, spacing: 10) {
                SecureField("Master password (at least 8 characters)", text: $password)
                    .fieldChrome(isError: attempted && tooShort)
                    .focused($focus, equals: 0)
                    .onSubmit { focus = 1 }
                SecureField("Confirm master password", text: $confirm)
                    .fieldChrome(isError: mismatch)
                    .focused($focus, equals: 1)
                    .onSubmit(create)
                Text(validationMessage ?? " ")
                    .font(.system(size: 11.5)).foregroundStyle(.red).frame(height: 14)
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text("PassCopy can't recover your master password. If you forget it, your passwords are lost.")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.08)))
                TouchIDToggle(isOn: $useTouchID).padding(.top, 4)
                Button("Create Vault", action: create)
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .padding(.top, 8)
                BackButton { step = .choose }.frame(maxWidth: .infinity).padding(.top, 6)
            }
            .frame(width: 320)
            .padding(.top, 24)
        }
        .onAppear { focus = 0 }
    }

    private var validationMessage: String? {
        if let error { return error }
        if attempted && tooShort { return "Use at least \(Session.minimumPasswordLength) characters." }
        if mismatch { return "Passwords don't match." }
        return nil
    }

    private func create() {
        attempted = true
        error = nil
        guard !tooShort else { focus = 0; return }
        guard confirm == password else { focus = 1; return }
        do {
            try session.createVault(masterPassword: password)
            if useTouchID && session.isBiometricsAvailable {
                try? session.setBiometricUnlock(enabled: true, masterPassword: password)
            }
        } catch {
            self.error = "Couldn't create the vault: \(error.localizedDescription)"
        }
    }
}

private struct ImportVaultStep: View {
    @Binding var step: OnboardingView.Step
    @Environment(Session.self) private var session
    @State private var fileURL: URL?
    @State private var password = ""
    @State private var useTouchID = true
    @State private var error: String?
    @FocusState private var passwordFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Text("Import a vault")
                .font(.system(size: 22, weight: .semibold))
                .padding(.top, 20)
            Text("Choose a .passcopy file and enter its master password.")
                .font(.system(size: 13)).foregroundStyle(.secondary).padding(.top, 6)

            VStack(alignment: .leading, spacing: 10) {
                Button(action: chooseFile) {
                    HStack(spacing: 10) {
                        Image(systemName: fileURL == nil ? "doc.badge.plus" : "doc.fill")
                            .font(.system(size: 18)).foregroundStyle(Theme.accent)
                        Text(fileURL?.lastPathComponent ?? "Choose File…")
                            .font(.system(size: 13))
                            .lineLimit(1).truncationMode(.middle)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.field).fill(Color(nsColor: .controlBackgroundColor)))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.field)
                        .strokeBorder(Color.primary.opacity(0.12), style: StrokeStyle(lineWidth: 1, dash: fileURL == nil ? [4, 3] : [])))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                SecureField("Vault master password", text: $password)
                    .fieldChrome(isError: error != nil)
                    .focused($passwordFocused)
                    .onSubmit(importVault)
                Text(error ?? " ").font(.system(size: 11.5)).foregroundStyle(.red).frame(height: 14)
                TouchIDToggle(isOn: $useTouchID)
                Button("Import Vault", action: importVault)
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .disabled(fileURL == nil || password.isEmpty)
                    .padding(.top, 8)
                BackButton { step = .choose }.frame(maxWidth: .infinity).padding(.top, 6)
            }
            .frame(width: 320)
            .padding(.top, 24)
        }
    }

    private func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.passcopyVault]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            fileURL = url
            error = nil
            passwordFocused = true
        }
    }

    private func importVault() {
        guard let fileURL, !password.isEmpty else { return }
        do {
            let preview = try session.previewImport(from: fileURL, password: password)
            try session.commitImport(preview)
            if useTouchID && session.isBiometricsAvailable {
                try? session.setBiometricUnlock(enabled: true, masterPassword: password)
            }
        } catch VaultError.wrongPassword {
            error = "Incorrect master password for this file."
            password = ""
        } catch VaultError.unsupportedVersion {
            error = "This file was created by a newer version of PassCopy."
        } catch {
            self.error = "This file isn't a valid PassCopy vault."
        }
    }
}
