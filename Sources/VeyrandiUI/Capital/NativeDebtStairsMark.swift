#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeDebtStairsChart: View {
        let old: NativeDebtStairs?
        let stairs: NativeDebtStairs
        let turn: Double
        @Binding var selection: Int?
        @State private var width: CGFloat = 0
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var scheme
        @Environment(\.horizontalSizeClass) private var widthClass

        var body: some View {
            NativeDebtStairsMark(
                old: old ?? stairs, stairs: stairs, target: turn, turn: turn, selection: selection,
                ink: NativeDebtStairsInk(
                    line: OverviewColors(palette: palette).ink, bead: Lumen.tint(palette), page: Lumen.card,
                    fill: NativeChartStyle.trackOpacity(scheme) * 1.6, plain: contrast == .increased)
            )
            .frame(height: widthClass == .regular ? 200 : 140)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .contentShape(.rect)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                width = $0
            }
            .gesture(SpatialTapGesture().onEnded { choose(at: $0.location.x) })
            .nativeScrubHaptic(selection)
            .accessibilityHidden(true)
        }

        private func choose(at offset: CGFloat) {
            let inset = NativeDebtStairsMark.bead
            guard width > inset * 2 else { return }
            let place = min(max((offset - inset) / (width - inset * 2), 0), 1)
            let step = stairs.step(at: direction == .rightToLeft ? 1 - place : place)
            selection = step == selection ? nil : step
        }
    }

    struct NativeDebtStairsInk: Sendable {
        let line: Color
        let bead: Color
        let page: Color
        let fill: Double
        let plain: Bool

        private var width: CGFloat { plain ? NativeChartStyle.currentLineWidth : NativeChartStyle.earlierLineWidth }
        var stroke: StrokeStyle { .init(lineWidth: width, lineCap: .round, lineJoin: .round) }
        var dashed: StrokeStyle {
            .init(lineWidth: width, lineCap: .round, lineJoin: .round, dash: NativeChartStyle.dash)
        }
    }

    private struct NativeDebtStairsMark: View, Animatable {
        static let bead = NativeChartStyle.selectedDotDiameter / 2
        let old: NativeDebtStairs
        let stairs: NativeDebtStairs
        let target: Double
        var turn: Double
        let selection: Int?
        let ink: NativeDebtStairsInk

        var animatableData: Double {
            get { turn }
            set { turn = newValue }
        }

        var body: some View {
            let time = Motion.settleTime(reaching: turn - target + 1)
            Canvas { [old, stairs, selection, ink] context, size in
                NativeDebtStairsPainter(
                    old: old, stairs: stairs, sink: Motion.phase(time, in: 0...0.6),
                    fall: Motion.phase(time, in: 0.25...1), ink: ink, size: size
                )
                .draw(selection, in: &context)
            }
        }
    }

    private struct NativeDebtStairsPainter {
        let old: NativeDebtStairs
        let stairs: NativeDebtStairs
        let sink: Double
        let fall: Double
        let ink: NativeDebtStairsInk
        let size: CGSize

        private var bead: CGFloat { NativeDebtStairsMark.bead }
        private var top: CGFloat { bead * 2 + 2 }
        private var floor: CGFloat { size.height - 1 }
        private var today: Double { NativeDebtStairs.mix(old.today, stairs.today, sink) }

        private func point(_ place: Double, _ level: Double) -> CGPoint {
            CGPoint(x: bead + (size.width - bead * 2) * place, y: floor - (floor - top) * level)
        }

        func draw(_ selection: Int?, in context: inout GraphicsContext) {
            if let selection { band(selection, in: &context) }
            borrowed(in: &context)
            planned(in: &context)
            recorded(in: &context)
            marker(in: &context)
        }

        private func band(_ selection: Int, in context: inout GraphicsContext) {
            guard stairs.treads.indices.contains(selection + 1) else { return }
            let start = point(stairs.treads[selection + 1].start, 0).x
            let end = selection + 2 < stairs.treads.count ? point(stairs.treads[selection + 2].start, 0).x : size.width
            let width = max(end - start, bead)
            context.fill(
                Path(
                    roundedRect: CGRect(x: min(start, size.width - width), y: 0, width: width, height: size.height),
                    cornerRadius: Lumen.barRadius),
                with: .color(ink.line.opacity(ink.fill)))
        }

        private func borrowed(in context: inout GraphicsContext) {
            var path = Path()
            path.move(to: point(0, 1))
            path.addLine(to: point(1, 1))
            context.stroke(
                path,
                with: .color(
                    ink.line.opacity(ink.plain ? NativeChartStyle.outlineOpacity : NativeChartStyle.guideOpacity)),
                style: .init(lineWidth: NativeChartStyle.ruleWidth, dash: NativeChartStyle.guideDash))
        }

        private func outline(_ range: ClosedRange<Double>) -> Path {
            var path = Path()
            path.addLines(
                NativeDebtStairs.corners(from: old, to: stairs, progress: sink, in: range)
                    .map { point($0.place, $0.level) })
            return path
        }

        private func area(_ outline: Path, _ range: ClosedRange<Double>) -> Path {
            var path = outline
            path.addLine(to: point(range.upperBound, 0))
            path.addLine(to: point(range.lowerBound, 0))
            path.closeSubpath()
            return path
        }

        private func recorded(in context: inout GraphicsContext) {
            guard today > 0 else { return }
            let line = outline(0...today)
            context.fill(area(line, 0...today), with: .color(ink.line.opacity(ink.fill)))
            context.stroke(line, with: .color(ink.line), style: ink.stroke)
        }

        private func planned(in context: inout GraphicsContext) {
            let line = outline(today...1)
            if stairs.ends {
                var inside = context
                inside.clip(to: area(line, today...1))
                var stripes = Path()
                for offset in stride(from: -size.height, to: size.width, by: 7) {
                    stripes.move(to: CGPoint(x: offset, y: 0))
                    stripes.addLine(to: CGPoint(x: offset + size.height, y: size.height))
                }
                inside.stroke(
                    stripes, with: .color(ink.line.opacity(NativeChartStyle.plannedStripeOpacity)),
                    lineWidth: NativeChartStyle.ruleWidth)
            }
            guard stairs.ends || stairs.level(at: today) > 0 else { return }
            context.stroke(line, with: .color(ink.line.opacity(NativeChartStyle.outlineOpacity)), style: ink.dashed)
        }

        private func marker(in context: inout GraphicsContext) {
            let level = NativeDebtStairs.mix(old.level(at: old.today), stairs.level(at: stairs.today), fall)
            let foot = point(today, level)
            let ball = CGRect(x: foot.x - bead, y: foot.y - bead * 2 - 1, width: bead * 2, height: bead * 2)
            context.fill(Path(ellipseIn: ball.insetBy(dx: -2, dy: -2)), with: .color(ink.page))
            context.fill(Path(ellipseIn: ball), with: .color(ink.bead))
        }
    }
#endif
