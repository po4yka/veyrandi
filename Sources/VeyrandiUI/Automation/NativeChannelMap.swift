#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeChannel: Hashable, Identifiable {
        let id: String
        let icon: SettingsIcon
        let isOpen: Bool
    }

    struct NativeChannelMap: View {
        let sources: [NativeChannel]
        let destinations: [NativeChannel]
        let waiting: Int
        @State private var pulse = 0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .body) private var glyph: CGFloat = 15
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line
        private let mark: CGFloat = 32
        private let tail = 0.22

        var body: some View {
            let paint = LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: scheme == .dark,
                plain: contrast == .increased, line: min(stroke, LumenReserveLook.weightLimit))
            GeometryReader { geometry in
                let size = geometry.size
                let hub = CGPoint(x: size.width / 2, y: size.height / 2)
                ZStack {
                    side(sources, isSource: true, hub: hub, size: size, paint: paint)
                    side(destinations, isSource: false, hub: hub, size: size, paint: paint)
                    hubMark(paint).position(hub)
                }
                .id(reduceMotion ? sources + destinations : []).transition(.opacity)
            }
            .frame(height: 136)
            .environment(\.layoutDirection, .leftToRight)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.long), value: sources + destinations)
            .onChange(of: waiting) { old, new in if new > old, !reduceMotion { pulse += 1 } }
            .accessibilityHidden(true)
        }

        private func side(
            _ channels: [NativeChannel], isSource: Bool, hub: CGPoint, size: CGSize, paint: LumenThreadPaint
        ) -> some View {
            ForEach(Array(channels.enumerated()), id: \.element.id) { index, channel in
                let end = CGPoint(
                    x: isSource ? mark / 2 : size.width - mark / 2,
                    y: size.height * (Double(index) + 0.5) / Double(channels.count))
                let line = NativeChannelLine(start: end, end: hub)
                line.stroke(
                    paint.ink.opacity(paint.dim),
                    style: .init(lineWidth: paint.weight(), lineCap: .round, dash: LumenThreadPaint.dash)
                )
                .opacity(channel.isOpen ? 0 : 1)
                line.trim(from: channel.isOpen || isSource ? 0 : 1, to: channel.isOpen || !isSource ? 1 : 0)
                    .stroke(paint.ink, style: paint.style())
                if channel.id == "wallet" { run(along: line, paint: paint) }
                Image(channel.icon.rawValue, bundle: .presentation).font(.system(size: min(glyph, 20)))
                    .symbolRenderingMode(.monochrome).foregroundStyle(paint.ink)
                    .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                    .frame(width: mark, height: mark).background(Lumen.card, in: .circle)
                    .overlay {
                        Circle().inset(by: paint.weight() / 2).stroke(
                            paint.ink.opacity(channel.isOpen ? 1 : paint.dim), lineWidth: paint.weight())
                    }
                    .position(end)
            }
        }

        private func hubMark(_ paint: LumenThreadPaint) -> some View {
            let isLit = waiting > 0
            return ZStack {
                Circle().fill(Lumen.card)
                Circle().stroke(isLit ? paint.tint : paint.ink, lineWidth: paint.weight(lit: isLit))
                if isLit {
                    Text(waiting, format: .number.locale(locale))
                        .font(Lumen.figureFont(17, weight: .semibold, relativeTo: .body))
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .contentTransition(reduceMotion ? .opacity : .numericText())
                } else {
                    Image(systemName: "book.closed").font(.system(size: min(glyph, 20) + 2))
                }
            }
            .foregroundStyle(paint.ink)
            .frame(width: 48, height: 48)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .animation(
                reduceMotion
                    ? Motion.settle(Motion.reduced) : Motion.settle().delay(Motion.seconds(Motion.medium)),
                value: waiting)
        }

        private func run(along line: NativeChannelLine, paint: LumenThreadPaint) -> some View {
            Color.clear.keyframeAnimator(initialValue: 0.0, trigger: pulse) { view, progress in
                view.overlay {
                    line.trim(from: max(0, progress - tail), to: min(1, progress))
                        .stroke(paint.tint, style: .init(lineWidth: paint.runWeight, lineCap: .round))
                }
            } keyframes: { _ in
                LinearKeyframe(1 + tail, duration: Motion.seconds(Motion.long), timingCurve: Motion.unitCurve)
                MoveKeyframe(0)
            }
        }
    }

    struct NativeChannelLine: Shape {
        let start: CGPoint
        let end: CGPoint

        func path(in rect: CGRect) -> Path {
            let bend = (start.x + end.x) / 2
            return Path {
                $0.move(to: start)
                $0.addCurve(to: end, control1: .init(x: bend, y: start.y), control2: .init(x: bend, y: end.y))
            }
        }
    }
#endif
