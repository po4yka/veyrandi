#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct LumenAccountRow<Balance: View>: View {
        let name: String
        let currency: Currency
        let excluded: Bool
        @ViewBuilder let balance: Balance
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                LumenAccountMonogram(name: hidden ? "" : name)
                    .dynamicTypeSize(...LumenAccountMonogram.largest)
                layout {
                    identity
                    if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                    balance.layoutPriority(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            .frame(minHeight: 60)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private var layout: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                : AnyLayout(HStackLayout(spacing: 0))
        }

        private var identity: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name).font(Font.allo(.body, weight: .medium)).foregroundStyle(.primary)
                    .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4) { captions(separated: true) }
                    VStack(alignment: .leading, spacing: 2) { captions(separated: false) }
                }
                .font(Font.allo(.footnote))
                .foregroundStyle(Lumen.secondaryInk)
            }
        }

        @ViewBuilder private func captions(separated: Bool) -> some View {
            if !hidden { Text(verbatim: currency.code) }
            if separated && !hidden && excluded { Text(verbatim: "·").accessibilityHidden(true) }
            if excluded { Text.shell("Not in totals") }
        }
    }
#endif
