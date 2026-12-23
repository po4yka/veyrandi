#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct ThreadReadout: View {
        let label: String
        let figure: (shown: String, spoken: String)
        let details: [FigureWords]
        var tint: Color?
        var lines = 2

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    if let tint { Capsule().fill(tint).frame(width: 4, height: 16).accessibilityHidden(true) }
                    Text(verbatim: label).font(Font.allo(.subheadline, weight: .medium))
                        .foregroundStyle(Lumen.secondaryInk)
                }
                LumenMoneyText(money: nil, size: .hero, time: figure)
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(details, id: \.self) { detail in
                        Text(verbatim: detail.shown).accessibilityLabel(Text(verbatim: detail.spoken))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(details.count..<max(details.count, lines), id: \.self) { _ in
                        Text(verbatim: " ").accessibilityHidden(true)
                    }
                }
                .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    struct ThreadRow<Below: View>: View {
        let name: String
        var note: String?
        let value: (shown: String, spoken: String)
        var tint: Color?
        var dim = false
        let selected: Bool
        let action: () -> Void
        @ViewBuilder let below: Below
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 4) {
                    VStack(alignment: .leading, spacing: 4) {
                        line
                        if textSize.isAccessibilitySize { figure }
                    }
                    below
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: [name, note, value.spoken].compactMap(\.self).joined(separator: ", ")))
            .accessibilityAddTraits(selected ? .isSelected : [])
        }

        private var line: some View {
            HStack(spacing: 12) {
                if let tint { Capsule().fill(tint).frame(width: 4, height: 20) }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { names }.fixedSize()
                    VStack(alignment: .leading, spacing: 4) { names }
                }
                if !textSize.isAccessibilitySize {
                    Spacer(minLength: 12)
                    figure
                }
            }
            .font(Font.allo(.body, weight: selected ? .medium : .regular))
        }

        private var figure: some View {
            Text(verbatim: value.shown).strikethrough(dim)
                .font(Font.allo(.body, weight: selected ? .medium : .regular)).monospacedDigit()
                .foregroundStyle(selected ? .primary : Lumen.secondaryInk)
        }

        @ViewBuilder private var names: some View {
            Text(verbatim: name).foregroundStyle(dim ? AnyShapeStyle(Lumen.secondaryInk) : AnyShapeStyle(.primary))
            if let note { Text(verbatim: note).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk) }
        }
    }

    struct ThreadAxisLabel {
        let place: Double
        let text: String
        var value: (shown: String, spoken: String)?

        var alignment: HorizontalAlignment {
            if place > 0.9 { return .trailing }
            return place < 0.1 ? .leading : .center
        }
    }

    struct ThreadAxis: View {
        let labels: [ThreadAxisLabel]
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .footnote) private var line: CGFloat = 18

        private var shown: [ThreadAxisLabel] {
            textSize.isAccessibilitySize ? [labels.first, labels.last].compactMap(\.self) : labels
        }

        var body: some View {
            ZStack(alignment: .topLeading) {
                ForEach(shown.indices, id: \.self) { index in
                    let item = shown[index]
                    GeometryReader { proxy in
                        let width = proxy.size.width
                        VStack(alignment: item.alignment, spacing: 0) {
                            if let value = item.value { Text(verbatim: value.shown).foregroundStyle(Color.primary) }
                            Text(verbatim: item.text)
                        }
                        .fixedSize()
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(
                            Text(verbatim: [item.text, item.value?.spoken].compactMap(\.self).joined(separator: ", "))
                        )
                        .alignmentGuide(.leading) { label in
                            let room = max(width - label.width, 0)
                            return -min(max(width * item.place - label.width / 2, 0), room)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            .frame(height: labels.contains { $0.value != nil } ? line * 2 : line, alignment: .top)
            .accessibilityHidden(labels.allSatisfy { $0.value == nil })
        }
    }

    struct ThreadRateRow: View {
        @Environment(\.nativePurchases) private var purchases

        var body: some View {
            if let purchases {
                NavigationLink {
                    NativeEarningBasisPage(session: purchases)
                } label: {
                    Text.shell("Set an hourly rate")
                }
                .accessibilityIdentifier("native.threads.setRate")
            } else {
                Text.shell("Not available: Set an hourly rate").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
#endif
