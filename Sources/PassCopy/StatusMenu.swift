import AppKit

@MainActor
final class StatusMenu: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    override init() {
        super.init()
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "key.fill", accessibilityDescription: "PassCopy")
            image?.isTemplate = true
            button.image = image
        }
        let menu = NSMenu()
        menu.addItem(withTitle: "Open Quick Access", action: nil, keyEquivalent: "")
        menu.addItem(withTitle: "Open PassCopy", action: nil, keyEquivalent: "")
        menu.addItem(withTitle: "Lock", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Settings…", action: nil, keyEquivalent: ",")
        menu.addItem(withTitle: "Quit PassCopy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }
}
