#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct ThreadFrame: Sendable {
        var paint: LumenThreadPaint
        let positive: Color
        let negative: Color
        let colorless: Bool

        var ink: Color { paint.ink }
        var weight: CGFloat { paint.weight() }

        mutating func fit(_ most: CGFloat) {
            guard weight > most else { return }
            paint = .init(
                ink: ink, tint: paint.tint, dark: paint.dark, plain: paint.plain, line: most - (weight - paint.line))
        }

        func stroke(_ path: Path, _ color: Color, dashed: Bool = false, in context: inout GraphicsContext) {
            var layer = context
            layer.blendMode = .copy
            layer.stroke(path, with: .color(color), style: style(dashed: dashed))
        }

        func style(dashed: Bool) -> StrokeStyle {
            var style = paint.style()
            if dashed { style.dash = LumenThreadPaint.dash }
            return style
        }

        func dot(at point: CGPoint, _ color: Color, in context: inout GraphicsContext) {
            let side = weight * 4
            context.fill(
                Path(ellipseIn: CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side)),
                with: .color(color))
        }
    }

    protocol ThreadDrawing: Sendable {
        func draw(in frame: ThreadFrame, _ context: inout GraphicsContext, _ size: CGSize)
    }

    struct ThreadMark<Drawing: ThreadDrawing>: View {
        let drawing: Drawing
        let height: CGFloat
        @Environment(\.accessibilityDifferentiateWithoutColor) private var colorless
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var body: some View {
            let frame = ThreadFrame(
                paint: .init(
                    ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: scheme == .dark,
                    plain: contrast == .increased, line: line),
                positive: Lumen.income, negative: Lumen.overspend, colorless: colorless)
            Canvas { @Sendable [drawing] context, size in
                guard size.width > 0 else { return }
                drawing.draw(in: frame, &context, size)
            }
            .frame(height: height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }

    struct ThreadScrub: ViewModifier {
        @Binding var selection: Int?
        let index: (UnitPoint) -> Int?
        @State private var extent = CGSize.zero
        @Environment(\.layoutDirection) private var direction

        func body(content: Content) -> some View {
            content
                .contentShape(.rect)
                .onGeometryChange(for: CGSize.self) {
                    $0.size
                } action: {
                    extent = $0
                }
                .gesture(
                    SpatialTapGesture().onEnded {
                        let tapped = index(at: $0.location)
                        selection = tapped == selection ? nil : tapped
                    }
                    .exclusively(
                        before: LongPressGesture(minimumDuration: 0.25)
                            .sequenced(before: DragGesture(minimumDistance: 0))
                            .onChanged { value in
                                guard case .second(true, let drag?) = value else { return }
                                selection = index(at: drag.location)
                            }
                    )
                )
                .nativeScrubHaptic(selection)
        }

        private func index(at point: CGPoint) -> Int? {
            guard extent.width > 0, extent.height > 0 else { return nil }
            let place = min(max(point.x / extent.width, 0), 1)
            return index(
                UnitPoint(
                    x: direction == .rightToLeft ? 1 - place : place, y: min(max(point.y / extent.height, 0), 1)))
        }
    }

    extension View {
        func threadScrub(_ selection: Binding<Int?>, index: @escaping (UnitPoint) -> Int?) -> some View {
            modifier(ThreadScrub(selection: selection, index: index))
        }
    }
#endif
