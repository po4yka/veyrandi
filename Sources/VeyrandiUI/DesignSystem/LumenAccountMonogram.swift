#if os(iOS)
    import SwiftUI

    /// The first letter of an account name in the palette tint on a soft wash. The mark has no color of its own:
    /// the identity colors belong to the categories, and a category color on an account would read as a link
    /// between them. An empty name (hidden mode, where each name starts with the same word) shows the wallet symbol.
    /// The mark is decorative to VoiceOver: the row reads the name. A caller applies
    /// `.dynamicTypeSize(...LumenAccountMonogram.largest)`, so that the name keeps the width at accessibility sizes.
    struct LumenAccountMonogram: View {
        let name: String
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .body) private var side: CGFloat = 40

        /// The first letter or digit of the name; a name with neither shows the wallet symbol.
        private var letter: String? {
            name.first(where: { $0.isLetter || $0.isNumber }).map { String($0).uppercased(with: locale) }
        }

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Lumen.innerRadius * 0.85, style: .continuous)
            let tint = Color(ShellTint.assetName(for: palette), bundle: .module)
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

        /// The largest text size of the mark and of a mark that stands in its place.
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
