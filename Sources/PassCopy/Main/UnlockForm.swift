import PassCopyCore
import SwiftUI

/// Master-password field + Touch ID button. Shared by the lock screen and Quick Access.
struct UnlockForm: View {
    @Environment(Session.self) private var session
    @Environment(AppServices.self) private var services
    /// Touch ID starts automatically only when the gate holds a request for this surface.
    var surface: BiometricPromptGate.Surface
    var compact = false
    var onUnlocked: () -> Void = {}

    @State private var password = ""
    @State private var error: String?
    @State private var shakes: CGFloat = 0
    @State private var busy = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: compact ? 10 : 14) {
            HStack(spacing: 8) {
                SecureField("Master Password", text: $password)
                    .fieldChrome(isError: error != nil)
                    .frame(height: compact ? 34 : 30)
                    .focused($focused)
                    .onSubmit(submitPassword)
                    .disabled(busy)
                    .modifier(Shake(animatableData: shakes))
                if session.isBiometricUnlockEnabled && session.isBiometricsAvailable {
                    Button(action: unlockWithBiometrics) {
                        Image(systemName: "touchid")
                            .font(.system(size: 17))
                            .foregroundStyle(Color(red: 0.93, green: 0.27, blue: 0.36))
                            .frame(width: 30, height: 30)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.Radius.field, style: .continuous)
                                    .fill(Color.primary.opacity(0.06))
                            )
                    }
                    .buttonStyle(.plain)
                    .help("Unlock with Touch ID")
                    .disabled(busy)
                }
            }
            Group {
                if let error {
                    Text(error).foregroundStyle(.red)
                } else if busy {
                    HStack(spacing: 6) { ProgressView().controlSize(.small); Text("Unlocking…") }
                        .foregroundStyle(.secondary)
                } else {
                    Text(" ")
                }
            }
            .font(.system(size: 11.5))
            .frame(height: 14)
        }
        .onAppear {
            focused = true
            autoTriggerIfRequested()
        }
        .onChange(of: services.biometricGate.pending) { autoTriggerIfRequested() }
    }

    private func autoTriggerIfRequested() {
        guard session.state == .locked, services.biometricGate.consume(surface) else { return }
        if session.isBiometricUnlockEnabled && session.isBiometricsAvailable { unlockWithBiometrics() }
    }

    private func submitPassword() {
        guard !password.isEmpty, !busy else { return }
        busy = true
        error = nil
        Task {
            // Let the spinner render before the (deliberately slow) key derivation runs.
            try? await Task.sleep(for: .milliseconds(30))
            defer { busy = false }
            do {
                try session.unlock(masterPassword: password)
                password = ""
                onUnlocked()
            } catch VaultError.wrongPassword {
                fail("Incorrect master password.")
            } catch VaultError.unsupportedVersion {
                fail("This vault was created by a newer version of PassCopy.")
            } catch {
                fail("The vault file could not be read.")
            }
        }
    }

    private func unlockWithBiometrics() {
        guard !busy else { return }
        busy = true
        error = nil
        Task {
            defer { busy = false; focused = true }
            do {
                try await session.unlockWithBiometrics()
                onUnlocked()
            } catch VaultError.biometricKeyInvalid {
                error = "Touch ID needs to be set up again. Enter your master password."
            } catch VaultError.corrupted {
                error = "The vault file could not be read."
            } catch VaultError.unsupportedVersion {
                error = "This vault was created by a newer version of PassCopy."
            } catch {
                // Cancelled or failed: fall back to the password field silently.
            }
        }
    }

    private func fail(_ message: String) {
        error = message
        password = ""
        withAnimation(.linear(duration: 0.35)) { shakes += 1 }
        focused = true
    }
}
