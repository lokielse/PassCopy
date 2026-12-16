import AppKit
import PassCopyCore
import SwiftUI

/// Development aid: `PassCopy --snapshot <dir>` renders each screen offscreen in light
/// and dark mode to PNG files, then exits. Uses a throwaway vault and no keychain.
@MainActor
enum Snapshots {
    final class MemoryKeyStore: VaultKeyStore {
        var key: Data?
        var hasKey: Bool { key != nil }
        func save(_ key: Data) throws { self.key = key }
        func load() throws -> Data? { key }
        func delete() throws { key = nil }
    }

    final class FakeBiometrics: BiometricAuthenticating, @unchecked Sendable {
        var isAvailable: Bool { true }
        func authenticate(reason: String) async throws { throw CancellationError() }
    }

    struct Scene {
        let name: String
        let size: CGSize
        let view: (AppServices) -> AnyView
        var prepare: (AppServices) throws -> Void = { _ in }
    }

    static func makeServices(state: Session.State) throws -> AppServices {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("passcopy-snap-\(UUID().uuidString).passcopy")
        let keyStore = MemoryKeyStore()
        let session = Session(file: VaultFile(url: url), keyStore: keyStore, biometrics: FakeBiometrics(), iterations: 1_000)
        if state != .noVault {
            try session.createVault(masterPassword: "password1")
            try session.setBiometricUnlock(enabled: true, masterPassword: "password1")
            for draft in sampleDrafts { try session.add(draft) }
            if state == .locked { session.lock() }
        }
        return AppServices(session: session, clipboard: ClipboardManager(pasteboard: NullPasteboard()))
    }

    static let sampleDrafts: [ItemDraft] = [
        ItemDraft(title: "GitLab (corp)", password: "Tr0ub4dor&3!x", username: "jdoe", website: "gitlab.corp.example.com", notes: "Use SSO for web; this is for CLI tokens."),
        ItemDraft(title: "Jenkins", password: "c0rrect-horse"),
        ItemDraft(title: "Grafana prod", password: "Gr@fana2026", username: "admin", website: "grafana.prod.example.com"),
        ItemDraft(title: "公司 VPN", password: "vpn#Pass123"),
        ItemDraft(title: "AWS Console", password: "aws!Secret9", username: "jdoe@example.com"),
        ItemDraft(title: "Database (staging)", password: "pg_stag1ng!", username: "postgres"),
        ItemDraft(title: "Wi-Fi Office", password: "office-wifi-2026"),
    ]

    final class NullPasteboard: PassCopyCore.Pasteboard {
        var changeCount = 0
        func writeSecret(_ value: String) -> Int { changeCount += 1; return changeCount }
        func clear() {}
    }

    static var scenes: [Scene] = [
        Scene(name: "onboarding", size: CGSize(width: 920, height: 600)) { s in AnyView(rootView(s)) },
        Scene(name: "lock", size: CGSize(width: 920, height: 600)) { s in AnyView(rootView(s)) },
        Scene(name: "vault", size: CGSize(width: 920, height: 600)) { s in AnyView(rootView(s)) },
        Scene(name: "empty-vault", size: CGSize(width: 920, height: 600)) { s in AnyView(rootView(s)) },
        Scene(name: "editor", size: CGSize(width: 480, height: 420)) { s in
            AnyView(ItemEditorView(item: s.session.items.first, onSaved: { _ in })
                .environment(s).environment(s.session))
        },
        Scene(name: "quick-access", size: QuickAccessController.panelSize) { s in quickAccess(s, query: "", moveDown: 1) },
        Scene(name: "quick-access-search", size: QuickAccessController.panelSize) { s in quickAccess(s, query: "g", moveDown: 0) },
        Scene(name: "quick-access-empty", size: QuickAccessController.panelSize) { s in quickAccess(s, query: "zzz", moveDown: 0) },
        Scene(name: "quick-access-copied", size: QuickAccessController.panelSize) { s in quickAccess(s, query: "", moveDown: 0, copied: true) },
        Scene(name: "quick-access-locked", size: QuickAccessController.panelSize) { s in quickAccess(s, query: "", moveDown: 0) },
        Scene(name: "settings", size: CGSize(width: 480, height: 470)) { s in
            AnyView(SettingsView().environment(s).environment(s.session))
        },
        Scene(name: "generator", size: CGSize(width: 340, height: 230)) { _ in
            AnyView(PasswordGeneratorView(onUse: { _ in }))
        },
    ]

    static func quickAccess(_ s: AppServices, query: String, moveDown: Int, copied: Bool = false) -> AnyView {
        let model = QuickAccessModel(session: s.session, clipboard: s.clipboard)
        model.reset()
        model.query = query
        for _ in 0..<moveDown { model.moveDown() }
        let presentation = QuickAccessPresentation()
        presentation.isPresented = true
        if copied { presentation.copiedMessage = "Password copied" }
        return AnyView(QuickAccessView(model: model, presentation: presentation, onUnlocked: {}, onSetUp: {})
            .environment(s).environment(s.session)
            .background(Color(nsColor: .systemTeal).opacity(0.35)))
    }

    static func rootView(_ s: AppServices) -> some View {
        RootView().environment(s).environment(s.session)
    }

    static func state(for scene: String) -> Session.State {
        switch scene {
        case "onboarding": .noVault
        case "lock", "quick-access-locked": .locked
        default: .unlocked
        }
    }

    static func run(outputDirectory: URL) {
        try? FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        for scene in scenes {
            for appearance in [NSAppearance.Name.aqua, .darkAqua] {
                do {
                    let services = try makeServices(state: state(for: scene.name))
                    if scene.name == "empty-vault" {
                        for item in services.session.items { try services.session.delete(id: item.id) }
                    }
                    let suffix = appearance == .aqua ? "light" : "dark"
                    let url = outputDirectory.appendingPathComponent("\(scene.name)-\(suffix).png")
                    try render(scene.view(services), size: scene.size, appearance: appearance, to: url)
                    print("wrote \(url.path)")
                } catch {
                    print("failed \(scene.name): \(error)")
                }
            }
        }
    }

    static func render(_ view: AnyView, size: CGSize, appearance: NSAppearance.Name, to url: URL) throws {
        let window = NSWindow(contentRect: NSRect(origin: CGPoint(x: -20_000, y: -20_000), size: size),
                              styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.appearance = NSAppearance(named: appearance)
        let hosting = NSHostingView(rootView: view.tint(Theme.accent).background(Color(nsColor: .windowBackgroundColor)))
        hosting.frame = NSRect(origin: .zero, size: size)
        window.contentView = hosting
        window.orderFrontRegardless()
        // Let SwiftUI lay out, run onAppear and settle animations.
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        hosting.layoutSubtreeIfNeeded()
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { return }
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])?.write(to: url)
        window.orderOut(nil)
    }
}
