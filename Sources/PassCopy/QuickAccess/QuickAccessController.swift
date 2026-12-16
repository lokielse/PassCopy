import AppKit
import Observation
import PassCopyCore
import SwiftUI

/// Presentation state shared between the controller and `QuickAccessView`.
@MainActor @Observable
final class QuickAccessPresentation {
    var isPresented = false
    var copiedMessage: String?
    /// Bumped on every show so the view can re-focus its field.
    var showCount = 0
}

@MainActor
final class QuickAccessController {
    static let panelSize = NSSize(width: Theme.Size.panelWidth + 2 * QuickAccessView.shadowInset, height: 560)

    private let services: AppServices
    private let model: QuickAccessModel
    private let presentation = QuickAccessPresentation()
    private lazy var panel: QuickAccessPanel = makePanel()
    private var keyMonitor: Any?
    private var isHiding = false

    init(services: AppServices) {
        self.services = services
        self.model = QuickAccessModel(session: services.session, clipboard: services.clipboard)
    }

    var isVisible: Bool { panel.isVisible && !isHiding }

    func toggle() {
        isVisible ? hide() : show()
    }

    func show() {
        if services.session.state == .locked { services.biometricGate.request(.quickAccess) }
        isHiding = false
        model.reset()
        presentation.copiedMessage = nil
        presentation.isPresented = false
        presentation.showCount += 1
        position()
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        installKeyMonitor()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = Theme.Animation.show
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }
        withAnimation(.easeOut(duration: Theme.Animation.show)) { presentation.isPresented = true }
    }

    func hide() {
        guard panel.isVisible, !isHiding else { return }
        isHiding = true
        removeKeyMonitor()
        withAnimation(.easeIn(duration: Theme.Animation.hide)) { presentation.isPresented = false }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = Theme.Animation.hide
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.isHiding else { return }
                self.panel.orderOut(nil)
                self.isHiding = false
                self.model.clear() // don't keep decrypted results around while hidden
            }
        })
    }

    private func makePanel() -> QuickAccessPanel {
        let panel = QuickAccessPanel(size: Self.panelSize)
        let root = QuickAccessView(
            model: model,
            presentation: presentation,
            onUnlocked: { [weak self] in self?.model.reset() },
            onSetUp: { [weak self] in
                self?.hide()
                self?.services.openMainWindow()
            })
            .environment(services)
            .environment(services.session)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(origin: .zero, size: Self.panelSize)
        panel.contentView = hosting
        panel.onResignKey = { [weak self] in
            guard let self else { return }
            // While locked, the Touch ID sheet takes key status; don't close under it.
            if self.services.session.state == .unlocked { self.hide() }
        }
        return panel
    }

    /// Horizontally centered on the screen with the mouse, top edge ~22% down.
    private func position() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }
        let size = Self.panelSize
        let top = visible.maxY - visible.height * 0.22 + QuickAccessView.shadowInset
        panel.setFrame(NSRect(x: visible.midX - size.width / 2, y: top - size.height, width: size.width, height: size.height),
                       display: false)
    }

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // Local monitors run on the main thread; pass plain values across the isolation boundary.
            let keyCode = event.keyCode
            let characters = event.charactersIgnoringModifiers
            let modifiers = event.modifierFlags
            let windowNumber = event.windowNumber
            let consumed = MainActor.assumeIsolated {
                guard let self else { return false }
                // An input method (e.g. Pinyin) is composing: arrows/Return/Esc belong to it.
                let isComposing = (self.panel.firstResponder as? NSTextView)?.hasMarkedText() ?? false
                return self.handleKey(keyCode: keyCode, characters: characters, modifiers: modifiers,
                                      windowNumber: windowNumber, isComposing: isComposing)
            }
            return consumed ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// Returns true when the event was consumed.
    private func handleKey(keyCode: UInt16, characters: String?, modifiers: NSEvent.ModifierFlags,
                           windowNumber: Int, isComposing: Bool) -> Bool {
        guard windowNumber == panel.windowNumber else { return false }
        guard let command = QuickAccessCommand.from(
            keyCode: keyCode, charactersIgnoringModifiers: characters, modifiers: modifiers, isComposing: isComposing)
        else { return false }

        if command == .dismiss { hide(); return true }
        // While locked, let Return reach the password field.
        guard services.session.state == .unlocked else { return false }
        guard presentation.copiedMessage == nil else { return true }

        if model.perform(command) {
            let message = command == .copyPassword ? "Password copied" : "Username copied"
            withAnimation(.easeOut(duration: 0.12)) { presentation.copiedMessage = message }
            DispatchQueue.main.asyncAfter(deadline: .now() + Theme.Animation.copiedFlash) { [weak self] in
                MainActor.assumeIsolated { self?.hide() }
            }
        }
        return true
    }
}
