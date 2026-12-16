import SwiftUI

enum Theme {
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 32
    }

    enum Radius {
        static let panel: CGFloat = 12
        static let row: CGFloat = 8
        static let card: CGFloat = 10
        static let avatar: CGFloat = 7
        static let field: CGFloat = 7
    }

    enum Size {
        static let panelWidth: CGFloat = 640
        static let rowHeight: CGFloat = 48
        static let searchFontSize: CGFloat = 20
        static let maxVisibleRows = 8
    }

    enum Animation {
        static let show: Double = 0.14
        static let hide: Double = 0.09
        static let copiedFlash: Double = 0.35
    }

    /// Brand blue in the spirit of 1Password's accent.
    static let accent = Color(red: 0.0, green: 0.45, blue: 0.93)

    /// Pleasant, well-separated avatar colors (work in light and dark).
    static let avatarColors: [Color] = [
        Color(red: 0.20, green: 0.47, blue: 0.96),
        Color(red: 0.55, green: 0.36, blue: 0.96),
        Color(red: 0.91, green: 0.33, blue: 0.51),
        Color(red: 0.96, green: 0.45, blue: 0.24),
        Color(red: 0.95, green: 0.65, blue: 0.13),
        Color(red: 0.20, green: 0.70, blue: 0.45),
        Color(red: 0.10, green: 0.64, blue: 0.70),
        Color(red: 0.38, green: 0.45, blue: 0.55),
        Color(red: 0.78, green: 0.30, blue: 0.85),
        Color(red: 0.85, green: 0.27, blue: 0.27),
    ]

    static let digitColor = Color(nsColor: .systemBlue)
    static let symbolColor = Color(nsColor: .systemOrange)
}
