import PassCopyCore
import SwiftUI

/// Rounded-square letter tile, colored deterministically from the title.
struct AvatarView: View {
    let title: String
    var size: CGFloat = 32

    var body: some View {
        let color = Theme.avatarColors[AvatarPalette.index(for: title, count: Theme.avatarColors.count)]
        RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
            .fill(LinearGradient(colors: [color.opacity(0.92), color], startPoint: .top, endPoint: .bottom))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .strokeBorder(.white.opacity(0.18), lineWidth: 0.5)
            )
            .overlay(
                Text(AvatarPalette.initial(for: title))
                    .font(.system(size: size * 0.46, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            )
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

