#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiPresentation

    extension LumenLabFrame {
        func dot(at point: CGPoint, color: Color, in context: inout GraphicsContext) {
            let side = weight * 4
            context.fill(
                Path(ellipseIn: CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side)),
                with: .color(color))
        }
    }

    struct LumenLabReadout: View {
        let label: String
        let figure: String
        let unit: String
        let detail: String
        var tint: Color?

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    if let tint { Capsule().fill(tint).frame(width: 4, height: 16).accessibilityHidden(true) }
                    Text(verbatim: label).font(Font.allo(.subheadline, weight: .medium))
                        .foregroundStyle(Lumen.secondaryInk)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) { value }
                    VStack(alignment: .leading, spacing: 2) { value }
                }
                Text(verbatim: detail).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private var value: some View {
            Text(verbatim: figure).font(VeyrandiTypography.font(.hero)).monospacedDigit()
            Text(verbatim: unit).font(Font.allo(.body)).foregroundStyle(Lumen.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    struct LumenLabThreadRow<Below: View>: View {
        let name: String
        var note = ""
        let value: String
        var tint: Color?
        var dim = false
        let selected: Bool
        let action: () -> Void
        @ViewBuilder let below: Below
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Button(action: action) {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        line
                        if textSize.isAccessibilitySize { figure.font(Font.allo(.body)) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .opacity(dim ? 0.55 : 1)
                    below
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }

        private var line: some View {
            HStack(spacing: 10) {
                if let tint { Capsule().fill(tint).frame(width: 4, height: 20) }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) { names }.fixedSize()
                    VStack(alignment: .leading, spacing: 2) { names }
                }
                if !textSize.isAccessibilitySize {
                    Spacer(minLength: 12)
                    figure
                }
            }
            .font(Font.allo(.body, weight: selected ? .medium : .regular))
        }

        private var figure: some View {
            Text(verbatim: value).monospacedDigit().foregroundStyle(selected ? .primary : Lumen.secondaryInk)
        }

        @ViewBuilder private var names: some View {
            Text(verbatim: name)
            if !note.isEmpty {
                Text(verbatim: note).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    struct LumenLabAxisLabel: Sendable {
        let place: Double
        let text: String
        var value: String?

        var alignment: HorizontalAlignment {
            if place > 0.9 { return .trailing }
            return place < 0.1 ? .leading : .center
        }
    }

    struct LumenLabAxis: View {
        let labels: [LumenLabAxisLabel]
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .footnote) private var line: CGFloat = 18

        private var shown: [LumenLabAxisLabel] {
            textSize.isAccessibilitySize ? [labels.first, labels.last].compactMap(\.self) : labels
        }

        var body: some View {
            ZStack(alignment: .topLeading) {
                ForEach(shown.indices, id: \.self) { index in
                    let item = shown[index]
                    VStack(alignment: item.alignment, spacing: 0) {
                        if let value = item.value { Text(verbatim: value).foregroundStyle(Color.primary) }
                        Text(verbatim: item.text)
                    }
                    .fixedSize()
                    .modifier(LumenLabPlaced(place: item.place))
                }
            }
            .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            .frame(height: labels.contains { $0.value != nil } ? line * 2 : line, alignment: .top)
            .accessibilityHidden(true)
        }
    }

    private struct LumenLabPlaced: ViewModifier {
        let place: Double

        func body(content: Content) -> some View {
            GeometryReader { proxy in
                content.alignmentGuide(.leading) { $0.width * place - proxy.size.width * place }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    struct LumenLabChoice<Value: Hashable & CaseIterable & RawRepresentable>: View
    where Value.RawValue == String, Value.AllCases: RandomAccessCollection {
        let title: String
        @Binding var selection: Value

        var body: some View {
            Picker(selection: $selection) {
                ForEach(Value.allCases, id: \.self) { Text(verbatim: $0.rawValue).tag($0) }
            } label: {
                Text(verbatim: title)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("lumenLab.\(title)")
        }

        static func launched(_ place: Int, or first: Value) -> Value {
            let words = LumenLabLaunch.state.split(separator: ".")
            return words.indices.contains(place) ? Value(rawValue: String(words[place])) ?? first : first
        }
    }

    enum LumenLabDays {
        static func text(_ days: Double) -> String {
            days.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "en_US")))
        }

        static func money(_ days: Double) -> String {
            (days * 160).formatted(.currency(code: "EUR").locale(Locale(identifier: "en_IE")))
        }

        static func time(_ minutes: Double) -> String {
            if minutes < 1 { return "<1 min" }
            if minutes < 60 { return "\(Int(minutes.rounded())) min" }
            return "\(text(minutes / 60)) h"
        }
    }
#endif
