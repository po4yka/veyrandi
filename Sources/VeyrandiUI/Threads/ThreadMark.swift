#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct ThreadFrame: Sendable {
        let ink: Color
        let tint: Color
        let positive: Color
        let negative: Color
        let plain: Bool
        let line: CGFloat

        var weight: CGFloat { line + (plain ? 0.6 : 0) }

        func strength(_ base: Double) -> Double { plain ? 1 : base }

        func stroke(_ path: Path, _ color: Color, in context: inout GraphicsContext) {
            context.stroke(
                path, with: .color(color),
                style: StrokeStyle(lineWidth: weight, lineCap: plain ? .butt : .round, lineJoin: .round))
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
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 1.4

        var body: some View {
            let frame = ThreadFrame(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), positive: Lumen.income,
                negative: Lumen.overspend, plain: contrast == .increased, line: line)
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
        let holds: Bool
        let index: (Double) -> Int?
        @State private var extent: CGFloat = 0
        @Environment(\.layoutDirection) private var direction

        func body(content: Content) -> some View {
            content
                .contentShape(.rect)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    extent = $0
                }
                .gesture(
                    SpatialTapGesture().onEnded {
                        let tapped = index(at: $0.location.x)
                        selection = tapped == selection ? nil : tapped
                    }
                    .exclusively(
                        before: LongPressGesture(minimumDuration: 0.25)
                            .sequenced(before: DragGesture(minimumDistance: 0))
                            .onChanged { value in
                                guard case .second(true, let drag?) = value else { return }
                                selection = index(at: drag.location.x)
                            }
                            .onEnded { _ in if !holds { selection = nil } }
                    )
                )
                .nativeScrubHaptic(selection)
        }

        private func index(at offset: CGFloat) -> Int? {
            guard extent > 0 else { return nil }
            let place = min(max(offset / extent, 0), 1)
            return index(Double(direction == .rightToLeft ? 1 - place : place))
        }
    }

    extension View {
        func threadScrub(
            _ selection: Binding<Int?>, holds: Bool = false, index: @escaping (Double) -> Int?
        ) -> some View {
            modifier(ThreadScrub(selection: selection, holds: holds, index: index))
        }
    }
#endif
