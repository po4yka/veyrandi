#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct ThreadReadout: View {
        let label: String
        let figure: (shown: String, spoken: String)
        let details: [FigureWords]
        var warning: FigureWords?
        var tint: Color?
        var lines = 2
        var cause: AnyHashable?
        var clear: (() -> Void)?
        var adjust: ((AccessibilityAdjustmentDirection) -> Void)?
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var clearance = 32.0

        private var words: [FigureWords] { details + [warning].compactMap(\.self) }
        private var spoken: String { ([figure.spoken] + words.map(\.spoken)).listed(in: locale) }

        var body: some View {
            let corner = Alignment(horizontal: .trailing, vertical: .firstTextBaseline)
            spokenContent.accessibilityIdentifier("native.threads.readout").overlay(alignment: corner) {
                if let clear {
                    Button(action: clear) {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Lumen.secondaryInk)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing).contentShape(.rect)
                    }
                    .buttonStyle(.plain).accessibilityLabel(Text.shell("Clear selection"))
                    .accessibilityIdentifier("native.threads.clear")
                }
            }
        }

        func selecting(_ choice: AnyHashable?, clear: (() -> Void)?) -> Self {
            var readout = self
            readout.cause = choice
            readout.clear = clear
            return readout
        }

        @ViewBuilder private var spokenContent: some View {
            if let adjust {
                content.accessibilityElement(children: .ignore).accessibilityLabel(Text(verbatim: label))
                    .accessibilityValue(Text(verbatim: spoken)).accessibilityAdjustableAction(adjust)
            } else {
                content.accessibilityElement(children: .combine).onChange(of: cause) {
                    AccessibilityNotification.Announcement("\(label), \(spoken)").post()
                }
            }
        }

        private var content: some View {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    if let tint { Capsule().fill(tint).frame(width: 4, height: 16).accessibilityHidden(true) }
                    Text(verbatim: label).font(Font.allo(.subheadline, weight: .medium))
                        .foregroundStyle(Lumen.secondaryInk)
                }
                .padding(.trailing, clear == nil ? 0 : clearance)
                ZStack(alignment: .leading) {
                    if !textSize.isAccessibilitySize {
                        LumenMoneyText(money: nil, size: .hero, time: ("0", "0")).opacity(0).accessibilityHidden(true)
                    }
                    LumenMoneyText(money: nil, size: .hero, time: figure)
                }
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(details, id: \.self) { line($0) }
                    if let warning {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Image(systemName: "exclamationmark.circle").foregroundStyle(Lumen.overspend)
                                .accessibilityHidden(true)
                            line(warning)
                        }
                    }
                    ForEach(words.count..<max(words.count, lines), id: \.self) { _ in
                        Text(verbatim: " ").accessibilityHidden(true)
                    }
                }
                .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private func line(_ words: FigureWords) -> some View {
            Text(verbatim: words.shown).accessibilityLabel(Text(verbatim: words.spoken))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    struct ThreadRow: View {
        static let inset: CGFloat = 16

        let name: String
        var note: String?
        let value: (shown: String, spoken: String)
        var summary: String?
        var tint: Color?
        var dim = false
        var selected = false
        var opens = false
        let action: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private var layout: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        }

        var body: some View {
            Button(action: action) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    layout {
                        names.frame(maxWidth: .infinity, alignment: .leading)
                        figure
                    }
                    if opens {
                        Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .font(Font.allo(.body, weight: selected ? .medium : .regular))
                .padding(.leading, tint == nil ? 0 : Self.inset)
                .overlay(alignment: .leading) { if let tint { Capsule().fill(tint).frame(width: 4) } }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                Text(verbatim: [name, note, value.spoken, summary].compactMap(\.self).listed(in: locale))
            )
            .accessibilityInputLabels([Text(verbatim: name)])
            .accessibilityAddTraits(selected ? .isSelected : [])
        }

        private var figure: some View {
            Text(verbatim: value.shown).strikethrough(dim).monospacedDigit()
                .foregroundStyle(selected ? .primary : Lumen.secondaryInk)
        }

        private var names: some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) { nameAndNote }.fixedSize()
                VStack(alignment: .leading, spacing: 4) { nameAndNote }
            }
        }

        @ViewBuilder private var nameAndNote: some View {
            Text(verbatim: name).foregroundStyle(dim ? AnyShapeStyle(Lumen.secondaryInk) : AnyShapeStyle(.primary))
            if let note { Text(verbatim: note).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk) }
        }
    }

    struct ThreadLegend: View {
        let text: String

        var body: some View {
            Text(verbatim: text).font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
        }
    }

    struct ThreadAxisLabel {
        let place: Double
        let text: String
        var value: String?

        var alignment: HorizontalAlignment { place > 0.9 ? .trailing : place < 0.1 ? .leading : .center }
    }

    struct ThreadAxis: View {
        let labels: [ThreadAxisLabel]

        var body: some View {
            ThreadAxisLayout(places: labels.map(\.place)) {
                ForEach(labels.indices, id: \.self) { index in
                    VStack(alignment: labels[index].alignment, spacing: 0) {
                        if let value = labels[index].value {
                            Text(verbatim: value).foregroundStyle(Color.primary)
                        }
                        Text(verbatim: labels[index].text)
                    }
                    .fixedSize()
                }
            }
            .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            .clipped().accessibilityHidden(true)
        }
    }

    private struct ThreadAxisLayout: Layout {
        private static let gap: CGFloat = 8

        let places: [Double]

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            CGSize(
                width: proposal.replacingUnspecifiedDimensions().width,
                height: subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            var taken: [CGRect] = []
            for (label, place) in zip(subviews, places) {
                let size = label.sizeThatFits(.unspecified)
                let room = max(bounds.width - size.width, 0)
                let start = min(max(bounds.width * place - size.width / 2, 0), room)
                var frame = CGRect(
                    origin: CGPoint(x: bounds.minX + start, y: bounds.maxY - size.height), size: size)
                if taken.contains(where: { $0.insetBy(dx: -Self.gap, dy: -1).intersects(frame) }) {
                    frame.origin.x = bounds.maxX + bounds.width + size.width
                } else {
                    taken.append(frame)
                }
                label.place(at: frame.origin, proposal: .unspecified)
            }
        }
    }

    struct ThreadCheck: View {
        static let width: CGFloat = 44

        let label: String
        @Binding var isOn: Bool

        var body: some View {
            Button {
                isOn.toggle()
            } label: {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle").imageScale(.large)
                    .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(Lumen.secondaryInk))
                    .frame(minWidth: Self.width, minHeight: 44, alignment: .leading).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityRepresentation { Toggle(isOn: $isOn) { Text(verbatim: label) } }
        }
    }

    struct ThreadRateRow: View {
        @Environment(\.nativePurchases) private var purchases

        var body: some View {
            if let purchases {
                NavigationLink {
                    NativeRateSetting(session: purchases)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Set an hourly rate")
                        Text.shell("Work time needs an hourly rate.").font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .accessibilityIdentifier("native.threads.setRate")
            } else {
                Text.shell("Not available: Set an hourly rate").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
#endif
