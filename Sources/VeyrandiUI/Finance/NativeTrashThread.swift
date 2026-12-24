#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiPresentation

    struct NativeTrashThread: Hashable {
        struct Loop: Identifiable, Hashable {
            let id: UUID
            let timeLeft: Double
        }

        static let room = 12

        private(set) var loops: [Loop]
        private(set) var returned: Set<UUID> = []

        init(_ loops: [Loop]) { self.loops = Array(loops.prefix(Self.room)) }

        var pulls: [Double] { loops.map { returned.contains($0.id) ? 0 : 1 } }
        var waiting: Int { loops.count - returned.count }

        mutating func update(_ current: [Loop], restored: Set<UUID>) {
            let shown = Set(loops.map(\.id))
            let present = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })
            let back = returned.union(restored).intersection(shown).subtracting(present.keys)
            let lost = shown.subtracting(back).subtracting(present.keys)
            let new = shown.count < Self.room && !shown.isSuperset(of: present.keys)
            guard lost.isEmpty, !new, current.isEmpty || back.count < shown.count else {
                self = .init(current)
                return
            }
            loops = loops.map { present[$0.id] ?? $0 }
            returned = back
        }
    }

    struct NativeTrashThreadMark: View {
        let thread: NativeTrashThread
        let still: Bool
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast

        private var fade: AnyTransition {
            .asymmetric(
                insertion: thread.waiting == 0 ? .opacity : .identity,
                removal: thread.waiting <= 1 ? .identity : .opacity)
        }

        var body: some View {
            ZStack {
                NativeTrashThreadLine(
                    loops: thread.loops, pulls: .init(values: thread.pulls),
                    paint: LumenThreadPaint(
                        tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased, line: line
                    )
                )
                .id(still ? thread.returned : nil)
                .transition(fade)
            }
            .flipsForRightToLeftLayoutDirection(true)
            .frame(maxWidth: 280)
            .frame(height: NativeTrashThreadPath.height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private struct NativeTrashThreadLine: View, Animatable {
        let loops: [NativeTrashThread.Loop]
        var pulls: NativeRadialFractions
        let paint: LumenThreadPaint

        var animatableData: NativeRadialFractions {
            get { pulls }
            set { pulls = newValue }
        }

        var body: some View {
            Canvas { [loops, pulls, paint] context, size in
                NativeTrashThreadPath(size: size, pulls: pulls.values, line: paint.weight(lit: true))
                    .draw(loops.map(\.timeLeft), paint, in: context)
            }
        }
    }

    struct NativeTrashThreadPath {
        static let height: CGFloat = 48
        static let step = 36.0
        static let drop = 36.0
        static let turn = 13.0

        let size: CGSize
        let pulls: [Double]
        let line: CGFloat

        private var step: Double { min(Self.step, (size.width - 2 * Self.turn) / Double(max(pulls.count, 1))) }
        private var start: Double { (size.width - step * Double(pulls.count)) / 2 }
        private var level: Double {
            let slack = pulls.max() ?? 0
            return size.height / 2 + (line / 2 - size.height / 2) * slack
        }

        private func point(_ index: Int, _ place: Double) -> CGPoint {
            let angle = place * 2 * .pi
            let across = start + step * (Double(index) + place) + Self.turn * pulls[index] * sin(angle)
            return CGPoint(x: across, y: level + Self.drop * pulls[index] * (1 - cos(angle)) / 2)
        }

        private func loop(_ index: Int) -> [CGPoint] { (0...48).map { point(index, Double($0) / 48) } }

        func draw(_ timeLeft: [Double], _ paint: LumenThreadPaint, in context: GraphicsContext) {
            var ink = Path()
            ink.move(to: CGPoint(x: line / 2, y: level))
            for index in pulls.indices { for point in loop(index) { ink.addLine(to: point) } }
            ink.addLine(to: CGPoint(x: size.width - line / 2, y: level))
            context.stroke(ink, with: .color(paint.ink.opacity(paint.dim)), style: paint.style())
            for index in pulls.indices {
                var lit = Path()
                lit.addLines(loop(index))
                context.stroke(
                    lit.trimmedPath(from: 0, to: min(max(timeLeft[index], 0), 1)),
                    with: .color(paint.tint.opacity(pulls[index])), style: paint.style(lit: true))
            }
        }
    }
#endif
