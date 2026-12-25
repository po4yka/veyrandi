#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeChangeBridgeFigure: Equatable {
        let bridge: NativeChangeBridge
        let colors: [Color]
        let named: Int
    }

    struct NativeChangeBridgeChart: View {
        let old: NativeChangeBridgeFigure?
        let figure: NativeChangeBridgeFigure
        let turn: Double
        @Binding var selection: Int?
        @State private var width: CGFloat = 0
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.horizontalSizeClass) private var widthClass

        var body: some View {
            NativeChangeBridgeMark(
                old: old ?? figure, figure: figure, target: turn, turn: turn, selection: selection,
                ink: OverviewColors(palette: palette).ink, bead: Lumen.tint(palette), page: Lumen.card,
                plain: contrast == .increased
            )
            .frame(height: widthClass == .regular ? 200 : 148)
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
            guard width > 0 else { return }
            let place = direction == .rightToLeft ? width - offset : offset
            let slot = Int(place / width * CGFloat(figure.bridge.count + 2)) - 1
            let chosen = (0..<figure.bridge.count).contains(slot) ? slot : nil
            selection = chosen == selection ? nil : chosen
        }
    }

    private struct NativeChangeBridgeMark: View, Animatable {
        static let bead = NativeChartStyle.selectedDotDiameter / 2
        let old: NativeChangeBridgeFigure
        let figure: NativeChangeBridgeFigure
        let target: Double
        var turn: Double
        let selection: Int?
        let ink: Color
        let bead: Color
        let page: Color
        let plain: Bool

        var animatableData: Double {
            get { turn }
            set { turn = newValue }
        }

        var body: some View {
            let time = Motion.settleTime(reaching: turn - target + 1)
            let line = StrokeStyle(
                lineWidth: plain ? NativeChartStyle.currentLineWidth : NativeChartStyle.earlierLineWidth,
                lineCap: .round)
            Canvas { [old, figure, selection, ink, bead, page, plain] context, size in
                let frame = NativeChangeBridge.frame(from: old.bridge, to: figure.bridge, time: time)
                let colors = frame.isNew ? figure.colors : old.colors
                let slots = CGFloat(frame.levels.count + 1)
                let slot = size.width / slots
                let gap = min(6, slot * 0.14)
                let top = Self.bead * 2 + 4
                let height = { (level: Double) in size.height - 2 - (size.height - 2 - top) * level }
                for (index, level) in frame.levels.enumerated() {
                    let isEnd = index == frame.levels.count - 1
                    var ledge = Path()
                    let joint = slot * CGFloat(index + 1)
                    ledge.move(to: CGPoint(x: index == 0 ? 1 : joint - gap, y: height(level)))
                    ledge.addLine(to: CGPoint(x: isEnd ? size.width - 1 : joint + gap, y: height(level)))
                    context.stroke(
                        ledge, with: .color(ink.opacity(index == 0 || isEnd ? 1 : NativeChartStyle.outlineOpacity)),
                        style: line)
                }
                for (index, ends) in zip(frame.levels, frame.levels.dropFirst()).enumerated() {
                    let edge = height(max(ends.0, ends.1))
                    let length = height(min(ends.0, ends.1)) - edge
                    guard length > 0.5 else { continue }
                    let step = CGRect(
                        x: slot * CGFloat(index + 1) + gap, y: edge, width: slot - gap * 2, height: max(length, 3))
                    let dim = selection ?? index == index ? 1 : plain ? 0.5 : NativeChartStyle.dimOpacity
                    let shape = Path(roundedRect: step, cornerRadius: min(Lumen.barRadius, step.height / 2))
                    let color = colors.indices.contains(index) ? colors[index] : ink
                    context.fill(shape, with: .color(page))
                    context.fill(shape, with: .color(color.opacity(dim)))
                }
                let walk = frame.bead * Double(frame.levels.count - 1)
                let below = min(Int(walk), frame.levels.count - 1)
                let above = min(below + 1, frame.levels.count - 1)
                let level = frame.levels[below] + (frame.levels[above] - frame.levels[below]) * (walk - Double(below))
                let center = CGPoint(
                    x: slot / 2 + (size.width - slot) * CGFloat(frame.bead), y: height(level) - Self.bead - 2)
                let bounds = { CGRect(origin: center, size: .zero).insetBy(dx: -$0, dy: -$0) }
                context.fill(Path(ellipseIn: bounds(Self.bead)), with: .color(page))
                context.fill(Path(ellipseIn: bounds(Self.bead - NativeChartStyle.segmentGap)), with: .color(bead))
            }
        }
    }
#endif
