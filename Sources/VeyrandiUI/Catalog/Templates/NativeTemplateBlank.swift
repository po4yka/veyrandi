#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    enum NativeTemplateFill {
        static let visible = 0.5

        static func ink(_ fill: Double, order: Int) -> Double {
            let start = 0.07 * Double(min(order, 8))
            return Motion.unitCurve.value(at: part(Motion.settleTime(reaching: fill), from: start, to: start + 0.42))
        }

        static func closed(_ ink: Double) -> Double { part(ink, from: 0, to: 0.5) }
        static func trace(_ ink: Double) -> Double { 1 - part(ink, from: 0.6, to: 1) }
        static func value(_ ink: Double) -> Double { part(ink, from: 0.3, to: 1) }

        private static func part(_ progress: Double, from start: Double, to end: Double) -> Double {
            min(max((progress - start) / (end - start), 0), 1)
        }
    }

    struct NativeTemplateThread<Outline: Shape>: View {
        let outline: Outline
        var closed = 0.0
        var largestScale = CGFloat.infinity
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

        var body: some View {
            let scale = min(textScale, largestScale)
            let paint = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased,
                line: LumenThreadPaint.line * scale)
            let gap: CGFloat = LumenThreadPaint.dash[1] * scale * CGFloat(1 - closed)
            let dash: [CGFloat] = [LumenThreadPaint.dash.reduce(0, +) * scale - gap, gap]
            outline.stroke(
                paint.ink.opacity(max(paint.dim, NativeTemplateFill.visible)),
                style: StrokeStyle(lineWidth: paint.weight(), dash: dash)
            )
            .accessibilityHidden(true)
        }
    }

    private struct NativeTemplateLine: Shape {
        func path(in rect: CGRect) -> Path {
            Path {
                $0.move(to: CGPoint(x: rect.minX, y: rect.midY))
                $0.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            }
        }
    }

    struct NativeTemplateRule: View {
        var width: CGFloat?
        var closed = 0.0
        @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

        var body: some View {
            let width = width.map { $0 * scale }
            NativeTemplateThread(outline: NativeTemplateLine(), closed: closed)
                .frame(minWidth: 0, idealWidth: width, maxWidth: width ?? .infinity)
                .frame(height: LumenThreadPaint.line * scale)
        }
    }

    struct NativeTemplateMark: View, Animatable {
        let identity: NativeEntityIdentity?
        var form = NativeEntityMark.Form.row
        var fill = 1.0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var animatableData: Double {
            get { fill }
            set { fill = newValue }
        }

        var body: some View {
            let ink = reduceMotion ? fill : NativeTemplateFill.ink(fill, order: 0)
            let shown = reduceMotion ? fill : NativeTemplateFill.value(ink)
            let ring = identity == nil ? 1 : reduceMotion ? 1 - fill : NativeTemplateFill.trace(ink)
            NativeEntityMark(identity: identity ?? .uncategorized, form: form)
                .scaleEffect(reduceMotion ? 1 : Motion.menuFrom + (1 - Motion.menuFrom) * shown)
                .opacity(identity == nil ? 0 : shown)
                .overlay {
                    NativeTemplateThread(
                        outline: Circle().inset(by: LumenThreadPaint.line / 2),
                        closed: identity == nil || reduceMotion ? 0 : NativeTemplateFill.closed(ink),
                        largestScale: 1.4
                    )
                    .opacity(ring)
                }
        }
    }

    private struct NativeTemplateInk: ViewModifier, Animatable {
        var fill: Double
        let order: Int
        let open: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var animatableData: Double {
            get { fill }
            set { fill = newValue }
        }

        func body(content: Content) -> some View {
            let still = open || reduceMotion
            let ink = NativeTemplateFill.ink(fill, order: order)
            let trace = open ? 1 : reduceMotion ? 1 - fill : NativeTemplateFill.trace(ink)
            content
                .opacity(reduceMotion && !open ? fill : 1)
                .mask(alignment: .leading) {
                    Rectangle().padding(-4)
                        .scaleEffect(x: still ? 1 : NativeTemplateFill.value(ink), anchor: .leading)
                }
                .overlay(alignment: .bottom) {
                    NativeTemplateRule(closed: still ? 0 : NativeTemplateFill.closed(ink))
                        .opacity(trace).offset(y: 4)
                }
        }
    }

    extension View {
        func nativeTemplateInk(_ fill: Double, order: Int, open: Bool = false) -> some View {
            modifier(NativeTemplateInk(fill: fill, order: order, open: open))
        }
    }

    struct NativeTemplateBlankRow: View {
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                NativeTemplateMark(identity: nil).overlay {
                    Image(systemName: "plus").font(Font.allo(.footnote, weight: .medium))
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text.shell("Add a template").frame(maxWidth: .infinity, alignment: .leading)
                        if !textSize.isAccessibilitySize { NativeTemplateRule(width: 60) }
                    }
                    NativeTemplateRule(width: 124).padding(.bottom, 8)
                }
            }
            .contentShape(.rect)
        }
    }
#endif
