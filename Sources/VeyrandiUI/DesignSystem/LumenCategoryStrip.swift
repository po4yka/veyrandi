#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenStripPart<Key: Hashable>: Hashable {
        let key: Key
        let fraction: Double
        let color: Color
    }

    private struct LumenStripLabelEntrance: ViewModifier {
        let sweep: Int
        let delay: Double

        func body(content: Content) -> some View {
            content.keyframeAnimator(initialValue: 1.0, trigger: sweep) { content, opacity in
                content.opacity(opacity)
            } keyframes: { _ in
                MoveKeyframe(0)
                LinearKeyframe(0, duration: Motion.seconds(Motion.long) + delay)
                LinearKeyframe(1, duration: Motion.seconds(Motion.short))
            }
        }
    }

    struct LumenCategoryStrip<Key: Hashable, Label: View>: View {
        let parts: [LumenStripPart<Key>]
        @Binding var selection: Key?
        var sweep = 0
        @ViewBuilder var label: (Key, CGFloat) -> Label

        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var scheme
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .caption) private var scaledHeight: CGFloat = 34
        @State private var chosen: Key?

        static var gap: CGFloat { 3 }
        static var minimumWidth: CGFloat { 8 }
        private static var lift: CGFloat { 3 }
        private static var caret: CGSize { CGSize(width: 10, height: 5) }
        private static var caretGap: CGFloat { 2 }

        static func widths(_ fractions: [Double], in width: CGFloat) -> [CGFloat] {
            let available = max(0, width - gap * CGFloat(max(0, fractions.count - 1)))
            let raw = fractions.map { max(0, available * CGFloat($0.isFinite ? $0 : 0)) }
            let needed = raw.reduce(0) { $0 + ($1 > 0 && $1 < minimumWidth ? minimumWidth - $1 : 0) }
            let spare = raw.reduce(0) { $0 + max(0, $1 - minimumWidth) }
            guard needed > 0, spare >= needed else { return raw }
            return raw.map { part in
                guard part > minimumWidth else { return part > 0 ? minimumWidth : 0 }
                return part - (part - minimumWidth) * needed / spare
            }
        }

        static func index(at offset: CGFloat, widths: [CGFloat]) -> Int? {
            guard !widths.isEmpty else { return nil }
            var leading: CGFloat = 0
            for (index, width) in widths.enumerated() {
                if offset < leading + width + gap / 2 { return index }
                leading += width + gap
            }
            return widths.count - 1
        }

        private var height: CGFloat { min(scaledHeight, 52) }

        private var shown: [LumenStripPart<Key>] { parts.filter { $0.fraction.isFinite && $0.fraction > 0 } }

        var body: some View {
            GeometryReader { geometry in
                let widths = Self.widths(shown.map(\.fraction), in: geometry.size.width)
                VStack(spacing: Self.caretGap) {
                    caret(widths)
                    ZStack(alignment: .leading) {
                        Capsule().fill(track).frame(height: height)
                        segments(widths)
                            .id(reduceMotion ? shown.map(\.key) : [])
                            .transition(.opacity)
                    }
                    .frame(height: height + Self.lift * 2)
                }
                .contentShape(.rect)
                .gesture(selectGesture(widths, in: geometry.size.width))
            }
            .frame(height: height + Self.lift * 2 + Self.caret.height + Self.caretGap)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: parts)
            .animation(reduceMotion ? Motion.fade : Motion.settle(Motion.short), value: selection)
            .nativeScrubHaptic(chosen)
            .accessibilityHidden(true)
        }

        private var ink: Color { OverviewColors(palette: palette).ink }
        private var track: Color { ink.opacity(NativeChartStyle.trackOpacity(scheme)) }

        @ViewBuilder private func caret(_ widths: [CGFloat]) -> some View {
            ZStack(alignment: .topLeading) {
                Color.clear
                if let index = shown.firstIndex(where: { $0.key == selection }) {
                    let center = widths[..<index].reduce(0) { $0 + $1 + Self.gap } + widths[index] / 2
                    LumenStripCaret().fill(ink)
                        .frame(width: Self.caret.width, height: Self.caret.height)
                        .padding(.leading, max(0, center - Self.caret.width / 2))
                        .id(reduceMotion ? AnyHashable(index) : AnyHashable(0))
                        .transition(.opacity)
                }
            }
            .frame(height: Self.caret.height)
        }

        private func segments(_ widths: [CGFloat]) -> some View {
            HStack(spacing: Self.gap) {
                ForEach(Array(shown.enumerated()), id: \.element.key) { index, part in
                    let width = widths[index]
                    let isSelected = selection == part.key
                    let shape = shape(index: index, width: width)
                    let delay = Double(index) * 0.06
                    shape.fill(part.color)
                        .overlay { if contrast != .increased { shape.fill(Self.light) } }
                        .overlay {
                            if contrast == .increased, isSelected { shape.strokeBorder(.primary, lineWidth: 2) }
                        }
                        .frame(width: width, height: height + (isSelected && !reduceMotion ? Self.lift * 2 : 0))
                        .shadow(color: glow(part.color, isSelected), radius: isSelected ? 7 : 0)
                        .opacity(selection == nil || isSelected ? 1 : (contrast == .increased ? 0.45 : 0.3))
                        .keyframeAnimator(initialValue: 1.0, trigger: sweep) { content, scale in
                            content.scaleEffect(x: scale, anchor: .leading)
                        } keyframes: { _ in
                            MoveKeyframe(0)
                            LinearKeyframe(0, duration: Motion.seconds(Motion.fast) + delay)
                            CubicKeyframe(1, duration: Motion.seconds(Motion.long))
                        }
                        .overlay(alignment: .leading) {
                            if index == 0 {
                                label(part.key, width)
                                    .transition(.opacity)
                                    .modifier(LumenStripLabelEntrance(sweep: sweep, delay: delay))
                            }
                        }
                        .zIndex(isSelected ? 1 : 0)
                }
            }
        }

        private func shape(index: Int, width: CGFloat) -> UnevenRoundedRectangle {
            let inner = min(6, width / 2)
            let end = min(height / 2, width / 2)
            let leading = index == 0 ? end : inner
            let trailing = index == shown.count - 1 ? end : inner
            return UnevenRoundedRectangle(
                topLeadingRadius: leading, bottomLeadingRadius: leading, bottomTrailingRadius: trailing,
                topTrailingRadius: trailing, style: .continuous)
        }

        private static var light: LinearGradient {
            LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0)], startPoint: .top, endPoint: .center)
        }

        private func glow(_ color: Color, _ isSelected: Bool) -> Color {
            guard isSelected, !reduceTransparency, contrast != .increased else { return .clear }
            return color.opacity(scheme == .dark ? 0.6 : 0.4)
        }

        private func choose(_ key: Key?) {
            chosen = key
            guard selection != key else { return }
            selection = key
        }

        private func key(at position: CGFloat, widths: [CGFloat], in width: CGFloat) -> Key? {
            let offset = direction == .rightToLeft ? width - position : position
            return Self.index(at: offset, widths: widths).map { shown[$0].key }
        }

        private func selectGesture(_ widths: [CGFloat], in width: CGFloat) -> some Gesture {
            SpatialTapGesture()
                .onEnded { value in
                    guard let key = key(at: value.location.x, widths: widths, in: width) else { return }
                    choose(selection == key ? nil : key)
                }
                .exclusively(
                    before: LongPressGesture(minimumDuration: 0.25)
                        .sequenced(before: DragGesture(minimumDistance: 0))
                        .onChanged { value in
                            guard case .second(true, let drag?) = value,
                                let key = key(at: drag.location.x, widths: widths, in: width), key != chosen
                            else { return }
                            choose(key)
                        }
                )
        }
    }

    private struct LumenStripCaret: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.minY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
                path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
                path.closeSubpath()
            }
        }
    }

    struct LumenCategoryBar: View {
        let fraction: Double
        let color: Color
        var faded = false
        var delay: Double = 0
        var sweep = 0
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        static var height: CGFloat { 6 }

        var body: some View {
            GeometryReader { geometry in
                let width = geometry.size.width * CGFloat(min(1, max(0, fraction.isFinite ? fraction : 0)))
                ZStack(alignment: .leading) {
                    Capsule().fill(OverviewColors(palette: palette).ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                    Capsule().fill(color)
                        .frame(width: width > 0 ? max(width, Self.height) : 0)
                        .opacity(faded ? (contrast == .increased ? 0.45 : 0.3) : 1)
                        .keyframeAnimator(initialValue: 1.0, trigger: sweep) { content, scale in
                            content.scaleEffect(x: scale, anchor: .leading)
                        } keyframes: { _ in
                            MoveKeyframe(0)
                            LinearKeyframe(0, duration: Motion.seconds(Motion.fast) + delay)
                            CubicKeyframe(1, duration: Motion.seconds(Motion.long))
                        }
                }
            }
            .frame(height: Self.height)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: fraction)
            .animation(Motion.fade, value: faded)
            .accessibilityHidden(true)
        }
    }
#endif
