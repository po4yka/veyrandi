#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeOverviewTile {
        var heading: some View {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: title).font(Font.allo(.subheadline, weight: .medium))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                chevron
            }
        }

        private var chevron: some View {
            Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
                .foregroundStyle(OverviewColors.secondaryLabel)
                .offset(x: pressed && !reduceMotion ? (layoutDirection == .rightToLeft ? -2 : 2) : 0)
                .animation(Motion.settle(Motion.fast), value: pressed)
        }
    }
#endif
