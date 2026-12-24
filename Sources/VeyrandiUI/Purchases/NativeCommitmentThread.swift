#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    @propertyWrapper
    struct CommitmentThread: DynamicProperty {
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        @MainActor var wrappedValue: LumenThreadPaint {
            LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: scheme == .dark,
                plain: contrast == .increased, line: min(line, LumenReserveLook.weightLimit))
        }
    }

    struct NativeCommitmentStrand {
        static let post: CGFloat = 11

        let paint: LumenThreadPaint
        let size: CGSize
        var startRing = false
        var endRing = false

        var ring: CGFloat { paint.headSide * 1.3 }
        var ahead: GraphicsContext.Shading { .color(paint.ink.opacity(paint.dim)) }
        var dashed: StrokeStyle {
            StrokeStyle(lineWidth: paint.weight(), lineCap: .butt, dash: LumenThreadPaint.dash)
        }
        var dashedRing: StrokeStyle {
            var style = dashed
            let fit = 2 * CGFloat.pi * ring / (6 * LumenThreadPaint.dash.reduce(0, +))
            style.dash = LumenThreadPaint.dash.map { $0 * fit }
            return style
        }

        private func inset(_ ringed: Bool) -> CGFloat {
            ringed ? ring + paint.weight(lit: true) / 2 : paint.headSide / 2
        }

        func place(_ share: Double) -> CGFloat {
            let start = inset(startRing)
            return start + CGFloat(min(max(share, 0), 1)) * (size.width - start - inset(endRing))
        }

        func point(_ share: Double) -> CGPoint { CGPoint(x: place(share), y: size.height / 2) }

        func thread(_ start: Double, _ end: Double, gap: CGFloat = 0) -> Path {
            let (first, last) = (place(start), place(end) - gap)
            guard last > first else { return Path() }
            return Path { path in
                path.move(to: CGPoint(x: first, y: size.height / 2))
                path.addLine(to: CGPoint(x: last, y: size.height / 2))
            }
        }

        func tick(_ share: Double, lines: CGFloat) -> Path {
            let center = point(share)
            let half = max(lines * paint.line - paint.weight(), 0) / 2
            return Path { path in
                path.move(to: CGPoint(x: center.x, y: center.y - half))
                path.addLine(to: CGPoint(x: center.x, y: center.y + half))
            }
        }

        func circle(_ share: Double) -> Path {
            let center = point(share)
            return Path(ellipseIn: CGRect(x: center.x - ring, y: center.y - ring, width: 2 * ring, height: 2 * ring))
        }
    }

    extension View {
        func commitmentStrand(_ paint: LumenThreadPaint) -> some View {
            frame(height: paint.line * 12).flipsForRightToLeftLayoutDirection(true)
        }

        func commitmentRedraw<Value: Hashable>(_ value: Value) -> some View {
            modifier(NativeCommitmentRedraw(value: value))
        }
    }

    private struct NativeCommitmentRedraw<Value: Hashable>: ViewModifier {
        let value: Value
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            ZStack {
                if reduceMotion { content.id(value).transition(.opacity) } else { content }
            }
        }
    }
#endif
