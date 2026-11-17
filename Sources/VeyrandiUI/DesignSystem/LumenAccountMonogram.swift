#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The first letter of an account name on a lit square in the color of the account, as a wallet card shows its
    /// issuer. A mark with no hue uses the palette tint on a soft wash. An empty name (hidden mode, where each name
    /// starts with the same word) shows the wallet symbol and no color.
    /// The mark is decorative to VoiceOver: the row reads the name. A caller applies
    /// `.dynamicTypeSize(...LumenAccountMonogram.largest)`, so that the name keeps the width at accessibility sizes.
    struct LumenAccountMonogram: View {
        let name: String
        /// The color of the account (`LumenAccountMonogram.hue`); the palette tint on a wash when nil.
        var hue: Color?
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
            .foregroundStyle(hue == nil ? tint : Color("OverviewOnIdentity", bundle: .module))
            .frame(width: side, height: side)
            .background {
                if let hue {
                    // A solid face that is lit from its top leading corner, as a card under the page light.
                    shape.fill(hue)
                        .overlay {
                            if contrast != .increased {
                                shape.fill(
                                    LinearGradient(
                                        colors: [.white.opacity(0.26), .white.opacity(0), .black.opacity(0.10)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                            }
                        }
                        .overlay { shape.strokeBorder(.white.opacity(contrast == .increased ? 0 : 0.18), lineWidth: 1) }
                } else {
                    shape.fill(tint.opacity(contrast == .increased ? 0.24 : 0.13))
                }
            }
            .accessibilityHidden(true)
        }

        /// The largest text size of the mark and of a mark that stands in its place.
        static let largest = DynamicTypeSize.xxxLarge

        /// The color of the account at `index` of the stored account order: the identity colors in table order, so
        /// that the first eight accounts each have their own color and an account keeps its color on every launch.
        /// The color carries no category meaning; the name and the letter identify the account.
        static func hue(at index: Int) -> Color {
            let colors = CategoryColor.allCases
            return OverviewColors.category(colors[index % colors.count])
        }
    }

    #Preview("Monograms") {
        HStack(spacing: 12) {
            LumenAccountMonogram(name: "Main card", hue: LumenAccountMonogram.hue(at: 0))
            LumenAccountMonogram(name: "наличные", hue: LumenAccountMonogram.hue(at: 3))
            LumenAccountMonogram(name: "Savings")
            LumenAccountMonogram(name: "")
        }
        .padding()
    }
#endif
