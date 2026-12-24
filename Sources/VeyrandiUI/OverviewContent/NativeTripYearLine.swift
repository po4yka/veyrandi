#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTripYearLine: View {
        static let rise: CGFloat = 36
        let year: NativeTripYear
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line

        var body: some View {
            let paint = LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: scheme == .dark,
                plain: contrast == .increased, line: min(stroke, LumenReserveLook.weightLimit))
            VStack(spacing: 4) {
                GeometryReader { geometry in
                    ZStack(alignment: .topLeading) {
                        thread(geometry.size.width, paint: paint)
                        ForEach(year.spans) { span in
                            arc(span, width: geometry.size.width, paint: paint)
                        }
                        head(geometry.size.width, paint: paint)
                    }
                    .id(reduceMotion ? year : nil).transition(.opacity)
                }
                .frame(height: Self.rise + 12)
                .environment(\.layoutDirection, .leftToRight)
                .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                HStack(spacing: 0) {
                    ForEach(year.months, id: \.self) { month in
                        Text(verbatim: name(month)).frame(maxWidth: .infinity)
                    }
                }
                .font(Font.allo(.caption)).foregroundStyle(Lumen.secondaryInk)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .accessibilityHidden(true)
        }

        private func thread(_ width: CGFloat, paint: LumenThreadPaint) -> some View {
            Canvas { [year] context, _ in
                let level = Self.rise + 4
                let part = { (start: Double, end: Double) in
                    Path {
                        $0.move(to: CGPoint(x: width * start, y: level))
                        $0.addLine(to: CGPoint(x: width * end, y: level))
                    }
                }
                for tick in year.ticks.dropFirst() {
                    var path = Path()
                    path.move(to: CGPoint(x: width * tick, y: level + 4))
                    path.addLine(to: CGPoint(x: width * tick, y: level + 7))
                    context.stroke(path, with: .color(paint.ink.opacity(paint.dim)), style: paint.style())
                }
                context.stroke(part(0, year.today), with: .color(paint.ink), style: paint.style())
                context.stroke(part(year.today, 1), with: .color(paint.ink.opacity(paint.dim)), style: paint.dashed)
            }
        }

        private func arc(_ span: NativeTripYear.Span, width: CGFloat, paint: LumenThreadPaint) -> some View {
            let frame = year.arc(span, width: width, rise: Self.rise)
            let edge = paint.weight()
            let passed = min(max(width * year.today - frame.minX, 0), frame.width)
            let line = NativeTripArc().stroke(paint.ink, style: paint.style(lit: span.holds(year.today)))
                .frame(width: frame.width, height: frame.height).padding(edge)
            let plan = NativeTripArc().stroke(paint.ink.opacity(paint.dim), style: paint.dashed)
                .frame(width: frame.width, height: frame.height).padding(edge)
            return ZStack {
                plan.mask(alignment: .trailing) { Rectangle().frame(width: frame.width - passed + edge) }
                line.mask(alignment: .leading) { Rectangle().frame(width: passed > 0 ? passed + edge : 0) }
            }
            .transition(NativeThreadDraw(place: CGSize(width: frame.minX - edge, height: frame.minY + 4 - edge)))
        }

        private func head(_ width: CGFloat, paint: LumenThreadPaint) -> some View {
            let level = year.headLift(width: width, rise: Self.rise)
            return Circle().fill(paint.tint).frame(width: paint.headSide, height: paint.headSide)
                .offset(x: width * year.today - paint.headSide / 2, y: Self.rise + 4 - level - paint.headSide / 2)
        }

        private func name(_ month: FinancialDate) -> String {
            NativeFinancialDay.display(month)?.formatted(.dateTime.month(.narrow).shown(in: locale)) ?? ""
        }
    }

    private struct NativeTripArc: Shape {
        func path(in rect: CGRect) -> Path {
            let pull = rect.minY - rect.height / 3
            return Path {
                $0.move(to: CGPoint(x: rect.minX, y: rect.maxY))
                $0.addCurve(
                    to: CGPoint(x: rect.maxX, y: rect.maxY), control1: CGPoint(x: rect.minX, y: pull),
                    control2: CGPoint(x: rect.maxX, y: pull))
            }
        }
    }

    private struct NativeThreadDraw: Transition {
        let place: CGSize

        func body(content: Content, phase: TransitionPhase) -> some View {
            content.mask(alignment: .leading) {
                Rectangle().scaleEffect(x: phase.isIdentity ? 1 : 0, anchor: .leading)
            }
            .offset(place)
        }
    }

    extension LumenThreadPaint {
        fileprivate var dashed: StrokeStyle {
            .init(lineWidth: weight(), lineCap: .round, dash: Self.dash)
        }
    }
#endif
