#if os(iOS)
    import SwiftUI

    /// The first letter of an account name on a soft tinted square, as a wallet card shows its issuer. An empty name
    /// (hidden mode, where each name starts with the same word) shows the wallet symbol.
    /// The mark is decorative to VoiceOver: the row reads the name. A caller applies
    /// `.dynamicTypeSize(...LumenAccountMonogram.largest)`, so that the name keeps the width at accessibility sizes.
    struct LumenAccountMonogram: View {
        let name: String
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .body) private var side: CGFloat = 36

        /// The first letter or digit of the name; a name with neither shows the wallet symbol.
        private var letter: String? {
            name.first(where: { $0.isLetter || $0.isNumber }).map { String($0).uppercased(with: locale) }
        }

        var body: some View {
            let tint = Color(ShellTint.assetName(for: palette), bundle: .module)
            Group {
                if let letter {
                    Text(verbatim: letter).font(.system(.subheadline, design: .rounded, weight: .bold))
                } else {
                    Image(systemName: "wallet.bifold").font(.footnote.weight(.semibold))
                }
            }
            .foregroundStyle(tint)
            .frame(width: side, height: side)
            .background(
                tint.opacity(contrast == .increased ? 0.24 : 0.13),
                in: .rect(cornerRadius: Lumen.innerRadius * 0.8, style: .continuous)
            )
            .accessibilityHidden(true)
        }

        /// The largest text size of the mark and of a mark that stands in its place.
        static let largest = DynamicTypeSize.xxxLarge
    }

    #Preview("Monograms") {
        HStack(spacing: 12) {
            LumenAccountMonogram(name: "Main card")
            LumenAccountMonogram(name: "наличные")
            LumenAccountMonogram(name: "")
        }
        .padding()
    }
#endif
