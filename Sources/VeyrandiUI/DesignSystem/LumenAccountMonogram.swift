#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenAccountMonogram: View {
        let name: String
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .body) private var side: CGFloat = 40

        private var letter: String? {
            name.first(where: { $0.isLetter || $0.isNumber }).map { String($0).uppercased(with: locale) }
        }

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Lumen.innerRadius * 0.85, style: .continuous)
            let tint = Color(ShellTint.assetName(for: palette), bundle: .presentation)
            Group {
                if let letter {
                    Text(verbatim: letter).font(.system(.callout, design: .rounded, weight: .bold))
                } else {
                    Image(systemName: "wallet.bifold").font(.footnote.weight(.semibold))
                }
            }
            .foregroundStyle(tint)
            .frame(width: side, height: side)
            .background(tint.opacity(contrast == .increased ? 0.24 : 0.13), in: shape)
            .accessibilityHidden(true)
        }

        static let largest = DynamicTypeSize.xxxLarge
    }

    #Preview("Monograms") {
        HStack(spacing: 12) {
            LumenAccountMonogram(name: "Main card")
            LumenAccountMonogram(name: "наличные")
            LumenAccountMonogram(name: "Savings")
            LumenAccountMonogram(name: "")
        }
        .padding()
    }
#endif
