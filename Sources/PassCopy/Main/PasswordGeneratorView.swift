import PassCopyCore
import SwiftUI

struct PasswordGeneratorView: View {
    let onUse: (String) -> Void
    @State private var length: Double = 20
    @State private var includeSymbols = true
    @State private var generated = PasswordGenerator.generate()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Generate Password").font(.system(size: 13, weight: .semibold))
            HStack {
                PasswordText(generated, revealed: true)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { regenerate() } label: { Image(systemName: "arrow.clockwise") }
                    .buttonStyle(.borderless)
                    .help("Regenerate")
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.primary.opacity(0.05)))
            HStack {
                Text("Length").font(.system(size: 12)).foregroundStyle(.secondary)
                Slider(value: $length, in: Double(PasswordGenerator.lengthRange.lowerBound)...Double(PasswordGenerator.lengthRange.upperBound))
                Text("\(Int(length.rounded()))").font(.system(size: 12, design: .monospaced)).frame(width: 24, alignment: .trailing)
            }
            Toggle("Symbols", isOn: $includeSymbols).toggleStyle(.checkbox).font(.system(size: 12))
            Button("Use Password") { onUse(generated) }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(16)
        .frame(width: 340)
        .onChange(of: Int(length.rounded())) { regenerate() }
        .onChange(of: includeSymbols) { regenerate() }
    }

    private func regenerate() {
        generated = PasswordGenerator.generate(length: Int(length.rounded()), includeSymbols: includeSymbols)
    }
}
