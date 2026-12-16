import SwiftUI

/// Keyboard hint like  [⌘][⇧][C] Copy password
struct KeycapLabel: View {
    let keys: [String]
    let label: String

    init(_ keys: String, label: String) {
        self.keys = keys.count <= 3 && !keys.contains(where: \.isLowercase)
            ? keys.map(String.init) : [keys]
        self.label = label
    }

    var body: some View {
        HStack(spacing: 5) {
            HStack(spacing: 2) {
                ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                    Text(key)
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 16, minHeight: 16)
                        .padding(.horizontal, key.count > 1 ? 4 : 0)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.07))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.5)
                        )
                }
            }
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }
}

