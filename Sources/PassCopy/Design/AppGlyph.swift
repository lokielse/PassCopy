import SwiftUI

/// The PassCopy mark: a key on a blue rounded square (original artwork).
struct AppGlyph: View {
    var size: CGFloat = 64

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(LinearGradient(
                colors: [Color(red: 0.16, green: 0.56, blue: 1.0), Color(red: 0.0, green: 0.38, blue: 0.88)],
                startPoint: .top, endPoint: .bottom))
            .overlay(
                Image(systemName: "key.horizontal.fill")
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(-45))
            )
            .shadow(color: .black.opacity(0.18), radius: size * 0.06, y: size * 0.03)
            .frame(width: size, height: size)
    }
}
