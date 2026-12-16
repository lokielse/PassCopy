import AppKit
import PassCopyCore

@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let session: Session
    private let actions: [Selector: () -> Void]
    private var lockItem: NSMenuItem!

    init(session: Session, openQuickAccess: @escaping () -> Void, openMain: @escaping () -> Void,
         lock: @escaping () -> Void, openSettings: @escaping () -> Void) {
        self.session = session
        self.actions = [
            #selector(openQuickAccessAction): openQuickAccess,
            #selector(openMainAction): openMain,
            #selector(lockAction): lock,
            #selector(openSettingsAction): openSettings,
        ]
        super.init()
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "key.horizontal.fill", accessibilityDescription: "PassCopy")
            image?.isTemplate = true
            button.image = image
        }
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        let quick = item("Open Quick Access", #selector(openQuickAccessAction), key: "p")
        quick.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(quick)
        menu.addItem(item("Open PassCopy", #selector(openMainAction)))
        menu.addItem(.separator())
        lockItem = item("Lock", #selector(lockAction))
        menu.addItem(lockItem)
        menu.addItem(.separator())
        menu.addItem(item("Settings…", #selector(openSettingsAction), key: ","))
        menu.addItem(withTitle: "Quit PassCopy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }

    func menuWillOpen(_ menu: NSMenu) {
        lockItem.isEnabled = session.state == .unlocked
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func openQuickAccessAction() { actions[#selector(openQuickAccessAction)]?() }
    @objc private func openMainAction() { actions[#selector(openMainAction)]?() }
    @objc private func lockAction() { actions[#selector(lockAction)]?() }
    @objc private func openSettingsAction() { actions[#selector(openSettingsAction)]?() }
}
