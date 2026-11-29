#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeOverviewTile {
        @ViewBuilder var heading: some View {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        LumenBadge(symbol: kind.overviewSymbol, hue: hue)
                        Spacer(minLength: 0)
                        chevron
                    }
                    Text(verbatim: title).font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                HStack(spacing: 8) {
                    LumenBadge(symbol: kind.overviewSymbol, hue: hue)
                    Text(verbatim: title).font(.subheadline.weight(.semibold))
                    Spacer(minLength: 0)
                    chevron
                }
            }
        }

        private var chevron: some View {
            Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                .foregroundStyle(OverviewColors.secondaryLabel)
                .offset(x: pressed && !reduceMotion ? (layoutDirection == .rightToLeft ? -2 : 2) : 0)
                .animation(Motion.settle(Motion.fast), value: pressed)
        }
    }
#endif
