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
        ItemDraft(title: "Corp VPN", password: "vpn#Pass123"),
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
        // README images (`make screenshots`): screens framed on a desktop-like backdrop.
        Scene(name: "readme-quick-access", size: CGSize(width: 1000, height: 600)) { s in
            AnyView(Wallpaper { quickAccessCard(s, query: "", moveDown: 1, height: 560) })
        },
        Scene(name: "readme-search", size: CGSize(width: 1000, height: 380)) { s in
            AnyView(Wallpaper { quickAccessCard(s, query: "g", moveDown: 0, height: 340) })
        },
        Scene(name: "readme-vault", size: CGSize(width: 1080, height: 720)) { s in
            AnyView(Wallpaper { WindowFrame(size: CGSize(width: 920, height: 600)) { rootView(s) } })
        },
        Scene(name: "readme-lock", size: CGSize(width: 1080, height: 720)) { s in
            AnyView(Wallpaper { WindowFrame(size: CGSize(width: 920, height: 600)) { rootView(s) } })
        },
        // GitHub social preview (Settings → Social preview), 1280×640.
        Scene(name: "readme-social", size: CGSize(width: 1280, height: 640)) { s in
            AnyView(Wallpaper {
                HStack(spacing: 48) {
                    VStack(alignment: .leading, spacing: 18) {
                        AppGlyph(size: 112)
                        Text("PassCopy").font(.system(size: 64, weight: .bold))
                        Text("Find a password. Copy it. Done.").font(.system(size: 30, weight: .medium)).opacity(0.85)
                        Text("Free macOS password manager\n⌘⇧P to search · ⌘⇧C to copy · Touch ID")
                            .font(.system(size: 22)).opacity(0.7).lineSpacing(6)
                    }
                    .frame(width: 470, alignment: .leading)
                    quickAccessCard(s, query: "g", moveDown: 0, height: 340).padding(.top, -40)
                }
                .frame(maxHeight: .infinity)
            })
        },
    ]

    /// Quick Access card without the panel's backdrop, so the wallpaper shows through.
    static func quickAccessCard(_ s: AppServices, query: String, moveDown: Int, copied: Bool = false, height: CGFloat) -> some View {
        let model = QuickAccessModel(session: s.session, clipboard: s.clipboard)
        model.reset()
        model.query = query
        for _ in 0..<moveDown { model.moveDown() }
        let presentation = QuickAccessPresentation()
        presentation.isPresented = true
        if copied { presentation.copiedMessage = "Password copied" }
        return QuickAccessView(model: model, presentation: presentation, onUnlocked: {}, onSetUp: {})
            .environment(s).environment(s.session)
            // Lay out at `height` without clipping: clipping leaves a visible box around the shadow.
            .frame(height: height, alignment: .top)
            .padding(.top, 40)
    }

    /// A soft macOS-style desktop gradient behind the content, content centered at the top.
    struct Wallpaper<Content: View>: View {
        @ViewBuilder var content: Content
        @Environment(\.colorScheme) private var scheme
        var body: some View {
            ZStack(alignment: .center) {
                LinearGradient(
                    colors: scheme == .dark
                        ? [Color(red: 0.10, green: 0.12, blue: 0.30), Color(red: 0.30, green: 0.12, blue: 0.40)]
                        : [Color(red: 0.55, green: 0.72, blue: 0.98), Color(red: 0.80, green: 0.66, blue: 0.96)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .ignoresSafeArea()
        }
    }

    /// Window-like frame: rounded corners, hairline border and shadow, vertically centered.
    struct WindowFrame<Content: View>: View {
        let size: CGSize
        @ViewBuilder var content: Content
        var body: some View {
            content
                // Stand-in for the hidden title bar the real window has.
                .frame(width: size.width, height: size.height - 52)
                .padding(.top, 52)
                .background(Color(nsColor: .windowBackgroundColor))
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 8) {
                        ForEach([Color(red: 1, green: 0.37, blue: 0.34), Color(red: 1, green: 0.74, blue: 0.18), Color(red: 0.16, green: 0.79, blue: 0.25)], id: \.self) {
                            Circle().fill($0).frame(width: 12, height: 12)
                        }
                    }
                    .padding(.leading, 20).padding(.top, 20)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.primary.opacity(0.12), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.30), radius: 30, y: 14)
                .frame(maxHeight: .infinity)
        }
    }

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
        case "lock", "quick-access-locked", "readme-lock": .locked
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
        // Render at 2x so images stay sharp on Retina displays.
        let scale = 2
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])?.write(to: url)
        window.orderOut(nil)
    }
}
