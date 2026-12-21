#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenDayLinePaint {
        static let height: CGFloat = 64
        static let bare: CGFloat = 24
        static let level: CGFloat = 20
        static let reach: CGFloat = 40
        static let lift: CGFloat = 15
        static let stub: CGFloat = 5
        static let extra: CGFloat = 0.8
        static let lit = 0.7
        static let out = 0.22
        static let held = 0.4

        let line: LumenDayLine
        let selection: Int?
        let hidden: Bool
        let kinds: [Color]
        let paint: LumenThreadPaint
        let flipped: Bool
        let size: CGSize

        private var inset: CGFloat { paint.headSide / 2 }
        private var span: CGFloat { max(size.width - 2 * inset, 1) }
        private var step: CGFloat { span / CGFloat(max(line.slots.count, 1)) }
        private var level: CGFloat { line.hasRecords ? Self.level : size.height / 2 }
        private var positive: Color { paint.plain ? paint.ink : Lumen.income }

        private func place(_ distance: CGFloat) -> CGFloat {
            flipped ? size.width - inset - distance : inset + distance
        }
        private func middle(_ slot: Int) -> CGFloat { place((CGFloat(slot) + 0.5) * step) }

        private func strength(_ slot: Int) -> Double {
            guard let selection else { return Self.lit }
            return selection == slot ? 1 : Self.out
        }

        private func kind(_ slot: Int) -> Color {
            guard !paint.plain, let kind = line.slots[slot].kind, kinds.indices.contains(kind) else { return paint.ink }
            return kinds[kind]
        }

        private func segment(_ start: CGPoint, _ end: CGPoint) -> Path {
            var path = Path()
            path.move(to: start)
            path.addLine(to: end)
            return path
        }

        private func across(_ start: CGFloat, _ end: CGFloat) -> Path {
            segment(CGPoint(x: place(start), y: level), CGPoint(x: place(end), y: level))
        }

        func draw(in context: inout GraphicsContext, label: String?) {
            for slot in 0..<line.reached where line.slots[slot].records > 0 && line.slots[slot].complete {
                if hidden {
                    let foot = CGPoint(x: middle(slot), y: level + Self.stub)
                    context.stroke(
                        segment(CGPoint(x: foot.x, y: level), foot), with: .color(paint.ink.opacity(strength(slot))),
                        style: paint.style())
                } else {
                    strand(slot, in: &context)
                    stem(slot, in: &context)
                }
            }
            thread(in: &context)
            if let selection, line.slots.indices.contains(selection) {
                paint.head(at: CGPoint(x: middle(selection), y: level), color: paint.tint, in: &context)
            } else if line.todaySlot != nil {
                let point = CGPoint(x: place(CGFloat(line.past) * span), y: level)
                paint.head(at: point, color: paint.tint, in: &context)
            }
            if let label, !hidden, let slot = line.slots.indices.first(where: line.breaks) {
                caption(label, below: slot, in: &context)
            }
        }

        private func thread(in context: inout GraphicsContext) {
            let end = line.hasRecords ? CGFloat(line.past) * span : 0
            if end < span {
                context.stroke(across(end, span), with: .color(paint.ink.opacity(Self.out)), style: paint.style())
            }
            guard line.hasRecords else { return }
            let shade = GraphicsContext.Shading.color(paint.ink.opacity(selection == nil ? Self.lit : Self.held))
            let dashed = StrokeStyle(lineWidth: paint.weight(), lineCap: .butt, dash: NativeChartStyle.dash)
            var start = 0
            while start < line.reached {
                let complete = line.slots[start].complete
                var finish = start + 1
                while finish < line.reached, line.slots[finish].complete == complete { finish += 1 }
                context.stroke(
                    across(CGFloat(start) * step, CGFloat(finish) * step), with: shade,
                    style: complete ? paint.style() : dashed)
                start = finish
            }
        }

        private func strand(_ slot: Int, in context: inout GraphicsContext) {
            let length = min(Self.reach, size.height - level - 4) * CGFloat(line.hang(slot))
            guard length > 0 else { return }
            let top = CGPoint(x: middle(slot), y: level)
            let foot = CGPoint(x: top.x, y: level + length)
            let power = strength(slot)
            context.stroke(
                segment(top, foot),
                with: .linearGradient(
                    Gradient(colors: [paint.ink.opacity(power), kind(slot).opacity(max(power, 0.3))]),
                    startPoint: top, endPoint: foot),
                style: paint.style())
            guard line.breaks(slot) else { return }
            let reach = min(step * 0.42, 4.5)
            for shift in [CGFloat(0), 3] {
                let height = level + length * 0.7 + shift
                context.stroke(
                    segment(CGPoint(x: top.x - reach, y: height + 1.5), CGPoint(x: top.x + reach, y: height - 1.5)),
                    with: .color(paint.ink), lineWidth: paint.plain ? 2 : 1)
            }
        }

        private func stem(_ slot: Int, in context: inout GraphicsContext) {
            let rise = Self.lift * CGFloat(line.rise(slot))
            guard rise > 0 else { return }
            let top = CGPoint(x: middle(slot), y: level - rise)
            context.stroke(
                segment(CGPoint(x: top.x, y: level), top), with: .color(positive.opacity(strength(slot))),
                style: paint.style())
            paint.head(at: top, color: positive, in: &context)
        }

        private func caption(_ label: String, below slot: Int, in context: inout GraphicsContext) {
            let text = context.resolve(
                Text(verbatim: label).font(Font.allo(.footnote, weight: .medium)).monospacedDigit()
                    .foregroundStyle(paint.ink.opacity(max(strength(slot), 0.5))))
            let half = text.measure(in: size).width / 2
            let center = min(max(middle(slot), half), max(size.width - half, half))
            context.draw(text, at: CGPoint(x: center, y: Self.height), anchor: .top)
        }
    }

    struct LumenDayLineMark: View {
        let line: LumenDayLine
        var selection: Int?
        var hidden = false
        var kinds: [Color] = []
        var amount: String?
        var select: (Int) -> Void = { _ in }
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line
        @ScaledMetric(relativeTo: .caption2) private var caption: CGFloat = 16
        @State private var width: CGFloat = 0

        private var label: String? {
            guard !hidden, line.slots.indices.contains(where: line.breaks) else { return nil }
            return amount
        }

        private var height: CGFloat {
            guard line.hasRecords else { return LumenDayLinePaint.bare }
            if line.marked == 1 { return 44 }
            return LumenDayLinePaint.height + (label == nil ? 0 : caption)
        }

        var body: some View {
            let paint = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased,
                line: stroke + LumenDayLinePaint.extra)
            let flipped = direction == .rightToLeft
            Canvas { context, size in
                LumenDayLinePaint(
                    line: line, selection: selection, hidden: hidden, kinds: kinds, paint: paint, flipped: flipped,
                    size: size
                )
                .draw(in: &context, label: label)
            }
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                width = $0
            }
            .gesture(
                SpatialTapGesture().onEnded { tap in
                    let inset = paint.headSide / 2
                    guard width > 2 * inset else { return }
                    let part = Double((tap.location.x - inset) / (width - 2 * inset))
                    if let slot = line.nearest(line.slot(at: flipped ? 1 - part : part)) { select(slot) }
                }
            )
            .nativeScrubHaptic(selection)
        }
    }
#endif
