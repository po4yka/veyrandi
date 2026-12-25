#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    extension View {
        func drawnFromLeading(_ direction: LayoutDirection) -> some View {
            environment(\.layoutDirection, .leftToRight).scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    enum NativeSubscriptionThread: Hashable, CaseIterable {
        case question, savings

        static let height: CGFloat = 24
    }

    struct NativeSubscriptionThreadKey: PreferenceKey {
        static let defaultValue: [NativeSubscriptionThread: Anchor<CGRect>] = [:]

        static func reduce(
            value: inout [NativeSubscriptionThread: Anchor<CGRect>],
            nextValue: () -> [NativeSubscriptionThread: Anchor<CGRect>]
        ) {
            value.merge(nextValue()) { $1 }
        }
    }

    struct NativeSubscriptionBead: Identifiable, Equatable {
        struct Key: Hashable {
            let subscription: EntityID<Subscription>
            let index: Int
        }

        struct Slot: Hashable {
            let thread: NativeSubscriptionThread
            let along: Double
            let pitch: Double
        }

        static let mostShown = 52

        let id: Key
        let slot: Slot
        let large: Bool

        static func string(_ lines: [SubscriptionCostLine], on thread: NativeSubscriptionThread) -> [Self] {
            let counts = lines.map { min(max($0.chargesPerYear ?? 0, 0), mostShown) }
            let places = counts.reduce(0, +) + max(0, counts.count { $0 > 0 } - 1)
            guard places > 0 else { return [] }
            let pitch = 1 / Double(places)
            var place = 0
            return zip(lines, counts).flatMap { line, count in
                defer { place += count > 0 ? count + 1 : 0 }
                return (0..<count).map { index in
                    Self(
                        id: .init(subscription: line.subscription, index: index),
                        slot: .init(thread: thread, along: (Double(place + index) + 0.5) * pitch, pitch: pitch),
                        large: count <= SubscriptionDecisionPoints.largeRenewalChargesPerYear)
                }
            }
        }
    }

    @propertyWrapper struct NativeSubscriptionPaint: DynamicProperty {
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var wrappedValue: LumenThreadPaint {
            LumenThreadPaint(
                tint: Lumen.tint(palette), dark: scheme == .dark, plain: contrast == .increased, line: line)
        }
    }

    struct NativeSubscriptionBeads: View {
        let beads: [NativeSubscriptionBead]
        let threads: [NativeSubscriptionThread: Anchor<CGRect>]
        let moving: EntityID<Subscription>?
        @NativeSubscriptionPaint private var paint
        @Environment(\.layoutDirection) private var direction
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let paint = self.paint
            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    ForEach(NativeSubscriptionThread.allCases, id: \.self) { thread in
                        if let rect = threads[thread].map({ proxy[$0] }) {
                            NativeSubscriptionThreadShape()
                                .stroke(paint.ink.opacity(paint.dim), style: paint.style())
                                .frame(width: rect.width, height: rect.height)
                                .offset(x: rect.minX, y: rect.minY)
                                .transition(.reviewStep(reduceMotion: reduceMotion))
                        }
                    }
                    ForEach(beads) { bead in
                        NativeSubscriptionBeadMark(
                            bead: bead, rect: threads[bead.slot.thread].map { proxy[$0] },
                            color: bead.slot.thread == .question ? paint.tint : paint.ink,
                            moves: bead.id.subscription == moving)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .drawnFromLeading(direction)
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }

    enum NativeSubscriptionThreadCurve {
        static let top: CGFloat = 5
        static let sag: CGFloat = 12

        static func point(_ along: Double, in rect: CGRect) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * along, y: rect.minY + top + 4 * sag * along * (1 - along))
        }
    }

    private struct NativeSubscriptionThreadShape: Shape {
        func path(in rect: CGRect) -> Path {
            typealias Curve = NativeSubscriptionThreadCurve
            var path = Path()
            path.move(to: Curve.point(0, in: rect))
            path.addQuadCurve(
                to: Curve.point(1, in: rect),
                control: CGPoint(x: rect.midX, y: rect.minY + Curve.top + 2 * Curve.sag))
            return path
        }
    }

    private struct NativeSubscriptionBeadMark: View {
        let bead: NativeSubscriptionBead
        let rect: CGRect?
        let color: Color
        let moves: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private static let staggered = 12

        private var delay: Double {
            Motion.seconds(Motion.stagger) * Double(min(bead.id.index, Self.staggered))
        }

        private var diameter: CGFloat { min(bead.large ? 10 : 7, max(2, (rect?.width ?? 0) * bead.slot.pitch * 0.8)) }

        private func depart(_ transaction: inout Transaction, _ duration: Duration) {
            guard moves, !reduceMotion else { return }
            transaction.animation = Motion.settle(duration).delay(delay)
        }

        private var transition: AnyTransition {
            guard !reduceMotion else { return .reviewStep(reduceMotion: true) }
            let arrival = Motion.settle().delay(Motion.seconds(Motion.short) + delay)
            return .asymmetric(
                insertion: .opacity.animation(arrival),
                removal: .opacity.animation(Motion.settle(Motion.fast)))
        }

        var body: some View {
            let point = NativeSubscriptionThreadCurve.point(bead.slot.along, in: rect ?? .zero)
            Circle().fill(color)
                .frame(width: diameter, height: diameter)
                .offset(x: point.x - diameter / 2)
                .transaction(value: point) { depart(&$0, Motion.medium) }
                .offset(y: point.y - diameter / 2)
                .transaction(value: point) { depart(&$0, Motion.long) }
                .opacity(rect == nil ? 0 : 1)
                .id(reduceMotion ? bead.slot.thread : nil)
                .transition(transition)
        }
    }
#endif
