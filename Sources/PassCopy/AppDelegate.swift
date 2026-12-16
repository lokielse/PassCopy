import AppKit
import PassCopyCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var services: AppServices!
    private var statusMenu: StatusMenu?
    private var mainWindow: MainWindowController!
    private var lockTriggers: LockTriggers?
    private var quickAccess: QuickAccessController!
    private var hotKey: GlobalHotKey?
    private var settingsWindow: SettingsWindowController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let session = Session(file: VaultFile(url: Self.vaultURL), keyStore: KeychainVaultKeyStore(), biometrics: LABiometricAuth())
        services = AppServices(session: session, clipboard: ClipboardManager(pasteboard: SystemPasteboard()))
        mainWindow = MainWindowController(services: services)
        services.openMainWindow = { [weak self] in self?.mainWindow.show() }
        settingsWindow = SettingsWindowController(services: services)
        services.openSettings = { [weak self] in self?.settingsWindow.show() }
        quickAccess = QuickAccessController(services: services)
        hotKey = GlobalHotKey(keyCode: GlobalHotKey.quickAccess.keyCode, modifiers: GlobalHotKey.quickAccess.modifiers) { [weak self] in
            self?.quickAccess.toggle()
        }

        statusMenu = StatusMenu(
            session: session,
            openQuickAccess: { [weak self] in self?.quickAccess.show() },
            openMain: { [weak self] in self?.mainWindow.show() },
            lock: { [weak self] in self?.lockNow() },
            openSettings: { [weak self] in self?.services.openSettings() })

        lockTriggers = LockTriggers { [weak self] in self?.lockNow() }
        LaunchAtLogin.configureDefaultIfNeeded()

        // First run: there's no vault yet, so show onboarding right away.
        if session.state == .noVault { mainWindow.show() }
    }

    /// Locks the vault and drops every decrypted copy held by the UI.
    private func lockNow() {
        services.session.lock()
        quickAccess.hide()
    }

    func applicationWillTerminate(_ notification: Notification) {
        services?.session.lock()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        mainWindow.show()
        return false
    }

    /// `PASSCOPY_VAULT_PATH` overrides the vault location (development only).
    static var vaultURL: URL {
        if let path = ProcessInfo.processInfo.environment["PASSCOPY_VAULT_PATH"], !path.isEmpty {
            return URL(fileURLWithPath: path)
        }
        return VaultFile.defaultURL
    }
}
