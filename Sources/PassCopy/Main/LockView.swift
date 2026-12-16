import PassCopyCore
import SwiftUI

struct LockView: View {
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            AppGlyph(size: 72)
            Text("PassCopy is locked")
                .font(.system(size: 22, weight: .semibold))
                .padding(.top, 20)
            Text("Enter your master password to unlock.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .padding(.top, 6)
            UnlockForm(surface: .mainWindow)
                .frame(width: 300)
                .padding(.top, 24)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(VisualEffectBackground(material: .underWindowBackground).ignoresSafeArea())
    }
}
