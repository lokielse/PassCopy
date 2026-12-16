import PassCopyCore
import SwiftUI

struct RootView: View {
    @Environment(Session.self) private var session

    var body: some View {
        Group {
            switch session.state {
            case .noVault: OnboardingView()
            case .locked: LockView()
            case .unlocked: VaultView()
            }
        }
        .frame(minWidth: 720, minHeight: 480)
        .tint(Theme.accent)
    }
}
