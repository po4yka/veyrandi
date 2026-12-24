#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenDayTrace: View {
        private static let widest = 16.0
        private static let least = 3.0
        let days: Int
        let amounts: [Double]
        let peak: Double
        let color: Color
        var faded = false
        var day: Int?
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette
        @Environment(\.layoutDirection) private var direction

        var body: some View {
            let dim = contrast == .increased ? 0.7 : NativeChartStyle.dimOpacity
            Canvas { context, size in
                let step = (size.width - Self.widest) / Double(max(1, days))
                let middle = size.height / 2
                let track = Path { path in
                    path.move(to: CGPoint(x: 0, y: middle))
                    path.addLine(to: CGPoint(x: size.width, y: middle))
                }
                context.stroke(
                    track, with: .color(OverviewColors(palette: palette).neutral.opacity(NativeChartStyle.dimOpacity)),
                    style: StrokeStyle(lineWidth: LumenThreadPaint.line, lineCap: .round))
                for (index, amount) in amounts.enumerated() where amount > 0 {
                    let side = max(Self.least, Self.widest * (amount / max(peak, amount)).squareRoot())
                    let place = CGRect(
                        x: Self.widest / 2 + (Double(index) + 0.5) * step - side / 2, y: middle - side / 2,
                        width: side, height: side)
                    let later = day.map { index > $0 } ?? false
                    context.fill(Path(ellipseIn: place), with: .color(color.opacity(faded || later ? dim : 1)))
                }
            }
            .frame(height: Self.widest)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }
#endif
