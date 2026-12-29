#if DEBUG
    #if os(iOS)
        import SwiftUI
        import VeyrandiCore
        import VeyrandiPresentation

        struct LumenLabShadowPage: View {
            @State private var variant = LumenLabMonthLaunch.variant
            @State private var state = LumenLabMonthLaunch.state
            @State private var shadow = LumenLabMonthLaunch.shadow
            @Environment(\.locale) private var locale
            @Environment(\.accessibilityReduceMotion) private var reduceMotion

            var body: some View {
                let sample = LumenLabMonthSample(state: state)
                let canShadow = state != .hidden && state != .noRate
                VStack(alignment: .leading, spacing: Lumen.cardGap) {
                    VStack(alignment: .leading, spacing: 12) {
                        LumenLabMonthHero(sample: sample)
                        if state != .hidden {
                            LumenLabShadowSentence(sample: sample, open: shadow && canShadow) {
                                guard canShadow else { return }
                                withAnimation(reduceMotion ? nil : Motion.settle()) { shadow.toggle() }
                            }
                        }
                        if shadow, canShadow {
                            switch variant {
                            case .first: EmptyView()
                            case .second: LumenLabShadowThreads(sample: sample).transition(.opacity)
                            case .third: LumenLabShadowTable(sample: sample).transition(.opacity)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text(verbatim: LumenLabMonthText(locale)("By day", "По дням"))
                            .font(Font.allo(.body, weight: .medium))
                        LumenLabColumns(
                            current: sample.monthDaily,
                            previous: variant == .first && shadow && canShadow ? sample.previousDaily : nil,
                            highlight: nil)
                        if variant == .first, shadow, canShadow { LumenLabShadowLegend() }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lumenCard()
                    LumenLabMonthControls(
                        variant: $variant, state: $state,
                        names: [.first: "A columns", .second: "B threads", .third: "C table"])
                    Toggle(isOn: $shadow) { Text(verbatim: "Shadow") }.lumenCard()
                }
                .environment(\.amountsHidden, state == .hidden)
            }
        }

        struct LumenLabShadowSentence: View {
            let sample: LumenLabMonthSample
            let open: Bool
            let action: () -> Void
            @Environment(\.locale) private var locale

            var body: some View {
                Button(action: action) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: sentence).font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        if sample.state != .noRate {
                            Image(systemName: open ? "chevron.up" : "chevron.down").font(Font.allo(.footnote))
                                .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityValue(Text(verbatim: open ? "On" : "Off"))
            }

            private var sentence: String {
                let text = LumenLabMonthText(locale)
                let period = text("1–18 November", "1–18 ноября")
                if sample.state == .noRate {
                    return text(
                        "The comparison with \(period) is incomplete: no rate for RUB.",
                        "Сравнение с \(period) неполное: нет курса для RUB.")
                }
                let amount = text.amount(abs(sample.difference))
                let more = text(
                    "\(amount) more than in November by this day.", "На \(amount) больше, чем в ноябре к этому дню.")
                let less = text(
                    "\(amount) less than in November by this day.", "На \(amount) меньше, чем в ноябре к этому дню.")
                return sample.difference >= 0 ? more : less
            }
        }

        struct LumenLabColumns: View {
            let current: [Double]
            let previous: [Double]?
            let highlight: Int?
            @Environment(\.nativePalette) private var palette

            var body: some View {
                let ink = OverviewColors(palette: palette).ink
                let shade = Lumen.secondaryInk.opacity(0.28)
                let top = max((current + (previous ?? [])).max() ?? 1, 1)
                Canvas { context, size in
                    let slot = size.width / CGFloat(LumenLabMonthSample.days)
                    func column(_ index: Int, _ value: Double, width: CGFloat) -> Path {
                        let height = max(CGFloat(value / top) * size.height, 2)
                        let rect = CGRect(
                            x: CGFloat(index) * slot + (slot - width) / 2, y: size.height - height, width: width,
                            height: height)
                        return Path(roundedRect: rect, cornerRadius: min(width / 2, 3))
                    }
                    for (index, value) in (previous ?? []).enumerated() {
                        context.fill(column(index, value, width: slot * 0.86), with: .color(shade))
                    }
                    for (index, value) in current.enumerated() {
                        context.fill(column(index, value, width: slot * 0.5), with: .color(ink))
                    }
                }
                .frame(height: 132)
                .accessibilityHidden(true)
                LumenPeriodAxis(
                    start: LumenLabMonthSample.date(1), end: LumenLabMonthSample.date(31),
                    fraction: Double(LumenLabMonthSample.today) / Double(LumenLabMonthSample.days))
            }
        }

        struct LumenLabShadowLegend: View {
            @Environment(\.locale) private var locale
            @Environment(\.nativePalette) private var palette

            var body: some View {
                let text = LumenLabMonthText(locale)
                HStack(spacing: 16) {
                    swatch(OverviewColors(palette: palette).ink, text("December", "Декабрь"))
                    swatch(Lumen.secondaryInk.opacity(0.28), text("November, shadow", "Ноябрь, тень"))
                }
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }

            private func swatch(_ color: Color, _ name: String) -> some View {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10)
                    Text(verbatim: name)
                }
            }
        }

        struct LumenLabShadowThreads: View {
            let sample: LumenLabMonthSample
            @Environment(\.dynamicTypeSize) private var textSize
            @Environment(\.locale) private var locale
            @Environment(\.nativePalette) private var palette

            var body: some View {
                let text = LumenLabMonthText(locale)
                let now = LumenLabMonthSample.cumulative(sample.monthDaily)
                let before = LumenLabMonthSample.cumulative(sample.previousDaily)
                let ink = OverviewColors(palette: palette).ink
                VStack(alignment: .leading, spacing: 8) {
                    Canvas { context, size in
                        let top = max((now + before).max() ?? 1, 1)
                        let slot = size.width / CGFloat(LumenLabMonthSample.days)
                        func point(_ index: Int, _ value: Double) -> CGPoint {
                            CGPoint(
                                x: CGFloat(index + 1) * slot,
                                y: size.height - CGFloat(value / top) * (size.height - 6) - 3)
                        }
                        func line(_ values: [Double]) -> Path {
                            var path = Path()
                            path.move(to: CGPoint(x: 0, y: size.height - 3))
                            for (index, value) in values.enumerated() { path.addLine(to: point(index, value)) }
                            return path
                        }
                        context.stroke(
                            line(before), with: .color(Lumen.secondaryInk.opacity(0.35)),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                        context.stroke(
                            line(now), with: .color(ink),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        let today = LumenLabMonthSample.today - 1
                        let upper = point(today, now[today])
                        let lower = point(today, before[today])
                        Self.mark(&context, from: upper, to: lower, ink: ink)
                    }
                    .frame(height: 120)
                    .accessibilityHidden(true)
                    if !textSize.isAccessibilitySize {
                        LumenPeriodAxis(
                        start: LumenLabMonthSample.date(1), end: LumenLabMonthSample.date(31),
                        fraction: Double(LumenLabMonthSample.today) / Double(LumenLabMonthSample.days))
                    }
                    let until = text.amount(LumenLabMonthSample.previousBySameDay)
                    let whole = text.amount(LumenLabMonthSample.previousMonth)
                    Text(verbatim: text(
                        "November by the 18th: \(until). Whole November: \(whole).",
                        "Ноябрь к 18-му: \(until). Весь ноябрь: \(whole)."))
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }

        extension LumenLabShadowThreads {
            static func mark(_ context: inout GraphicsContext, from upper: CGPoint, to lower: CGPoint, ink: Color) {
                var gap = Path()
                gap.move(to: upper)
                gap.addLine(to: lower)
                context.stroke(gap, with: .color(ink), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                let dot = CGRect(x: upper.x - 4, y: upper.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: dot), with: .color(ink))
            }
        }

        struct LumenLabShadowTable: View {
            let sample: LumenLabMonthSample
            @Environment(\.dynamicTypeSize) private var textSize
            @Environment(\.locale) private var locale
            @Environment(\.nativePalette) private var palette

            var body: some View {
                let text = LumenLabMonthText(locale)
                let share = sample.difference / 455
                let rows: [(String, Double, CategoryColor)] = [
                    (text("Groceries", "Продукты"), 210 * share, .groceries),
                    (text("Eating out", "Кафе и рестораны"), 160 * share, .eating),
                    (text("Transport", "Транспорт"), 85 * share, .transport),
                ]
                let top = rows.map(\.1).max() ?? 1
                VStack(alignment: .leading, spacing: 12) {
                    bar(text("December 1–18", "1–18 декабря"), sample.monthSpent, OverviewColors(palette: palette).ink)
                    bar(
                        text("November 1–18", "1–18 ноября"), LumenLabMonthSample.previousBySameDay,
                        Lumen.secondaryInk.opacity(0.35))
                    Divider()
                    ForEach(rows, id: \.0) { name, value, color in
                        let layout = textSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
                        layout {
                            Circle().fill(OverviewColors.category(color)).frame(width: 10, height: 10)
                                .accessibilityHidden(true)
                            Text(verbatim: name).font(Font.allo(.subheadline))
                            Spacer(minLength: 8)
                            Capsule().fill(OverviewColors.category(color).opacity(0.6))
                                .frame(width: CGFloat(value / top) * 64, height: 6).accessibilityHidden(true)
                            Text(verbatim: "+" + text.amount(value)).font(Font.allo(.subheadline)).monospacedDigit()
                            Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                                .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                    }
                }
                .padding(.top, 4)
            }

            private func bar(_ name: String, _ value: Double, _ color: Color) -> some View {
                let largest = max(sample.monthSpent, LumenLabMonthSample.previousBySameDay)
                return VStack(alignment: .leading, spacing: 4) {
                    if textSize.isAccessibilitySize {
                        Text(verbatim: name).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        LumenMoneyText(money: LumenLabMonthSample.money(value), size: .row)
                    } else {
                        HStack {
                            Text(verbatim: name).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                            Spacer(minLength: 8)
                            LumenMoneyText(money: LumenLabMonthSample.money(value), size: .row)
                        }
                    }
                    GeometryReader { proxy in
                        Capsule().fill(color).frame(width: proxy.size.width * CGFloat(value / largest), height: 8)
                    }
                    .frame(height: 8)
                    .accessibilityHidden(true)
                }
            }
        }
    #endif
#endif
