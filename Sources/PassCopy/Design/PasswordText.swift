import SwiftUI

/// Password display: dots when hidden; monospaced with colored digits/symbols when revealed.
struct PasswordText: View {
    let password: String
    let revealed: Bool
    var fontSize: CGFloat = 13

    init(_ password: String, revealed: Bool, fontSize: CGFloat = 13) {
        self.password = password
        self.revealed = revealed
        self.fontSize = fontSize
    }

    var body: some View {
        if revealed {
            Text(colored)
                .font(.system(size: fontSize + 1, design: .monospaced))
                .textSelection(.enabled)
        } else {
            Text(String(repeating: "•", count: min(max(password.count, 8), 16)))
                .font(.system(size: fontSize + 1, weight: .bold))
                .kerning(1.5)
                .foregroundStyle(.primary)
        }
    }

    private var colored: AttributedString {
        var result = AttributedString()
        for ch in password {
            var piece = AttributedString(String(ch))
            if ch.isNumber {
                piece.foregroundColor = Theme.digitColor
            } else if !ch.isLetter {
                piece.foregroundColor = Theme.symbolColor
            }
            result += piece
        }
        return result
    }
}

