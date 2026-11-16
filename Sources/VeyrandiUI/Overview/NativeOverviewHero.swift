#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Cash flow hero of the Overview (docs/design/overview-visual-foundation.md, widget 1). The lead hero sits
    /// on a frosted plate over the Lumen light; a hero in the page flow sits on its card. The words, the actions,
    /// and the accessible label come from `DifferenceCardContent`, as in the Difference card.
    struct NativeOverviewHero: View {
        let summary: DifferenceSummary
        let snapshot: NativeOverviewSnapshot
        let surface: DifferenceCardSurface
        let onIntent: (DifferenceCardIntent) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativeBookWritable) private var writable
        // The loading placeholders grow with the text that they stand for, so the plate keeps its height on load.
        @ScaledMetric(relativeTo: .caption) private var captionLine: CGFloat = 14
        @ScaledMetric(relativeTo: .largeTitle) private var figureLine: CGFloat = 52
        @ScaledMetric(relativeTo: .title3) private var sentenceLine: CGFloat = 18

        static let plateRadius: CGFloat = Lumen.cardRadius + 4

        var body: some View {
            let content = DifferenceCardContent(summary: summary, locale: locale)
            VStack(alignment: .leading, spacing: 16) {
                if surface == .page {
                    Button {
                        onIntent(.openDetail)
                    } label: {
                        LumenCardHeader(title: "Cash flow", symbol: "arrow.left.arrow.right")
                    }
                    .buttonStyle(.plain)
                }
                VStack(alignment: .leading, spacing: 14) {
                    region(content)
                    if content.state == .loading {
                        LumenPlaceholder(height: 10).padding(.top, 4)
                    } else if let flow {
                        NativeOverviewHeroFlow(
                            flow: flow, query: snapshot.query,
                            amounts: !content.sentences.contains { if case .flow = $0 { true } else { false } }
                        ) {
                            onIntent(.openDetail)
                        }
                        .transition(.opacity)
                    }
                }
                if let action = content.action, writable || action.intent != .addTransaction {
                    Button {
                        onIntent(action.intent)
                    } label: {
                        Label {
                            Text(verbatim: action.title)
                        } icon: {
                            content.image(action.glyph)
                        }
                        .font(.headline)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }
            }
            .modifier(HeroSurface(lead: surface == .lead, opaque: reduceTransparency || contrast == .increased))
            .lumenHeroPlateBeat(
                trigger: snapshot.query.period, cornerRadius: Self.plateRadius, enabled: surface == .lead
            )
            .transaction(value: summary.isHidden) { transaction in
                transaction.animation = summary.isHidden || reduceMotion ? nil : Motion.fade
            }
            .transaction { transaction in
                if reduceMotion { transaction.animation = nil }
            }
        }

        /// The caption, the figure, and the summary text: one button that opens the detail and keeps the actions.
        private func region(_ content: DifferenceCardContent) -> some View {
            Button {
                onIntent(.openDetail)
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    if content.state == .loading {
                        LumenPlaceholder(width: min(captionLine * 11, 240), height: captionLine)
                    } else {
                        content.captionText
                    }
                    figure(content)
                        .id(content.motionIdentity)
                        .transition(.opacity)
                        .frostOnShow(hidden: hidden)
                        .animation(reduceMotion ? nil : Motion.settle(), value: content.hero)
                        .lumenHeroFigureRoll(trigger: snapshot.query.period)
                    if content.state == .loading {
                        loadingText
                    } else {
                        DifferenceCardText(content: content, size: surface == .lead ? .lead : .card)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.lumenPress)
            .accessibilityIdentifier("summary.difference")
            .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
            .accessibilityActions {
                ForEach(content.menu, id: \.self) { item in
                    Button {
                        onIntent(item.intent)
                    } label: {
                        Text(verbatim: item.title)
                    }
                }
            }
            .contextMenu {
                ForEach(content.menu, id: \.self) { item in
                    Button {
                        onIntent(item.intent)
                    } label: {
                        Label {
                            Text(verbatim: item.title)
                        } icon: {
                            content.image(item.glyph)
                        }
                    }
                }
            }
        }

        @ViewBuilder private func figure(_ content: DifferenceCardContent) -> some View {
            switch content.hero {
            case .value(let money):
                LumenMoneyText(
                    money: money, size: surface == .lead ? .hero : .card, signed: true,
                    estimated: content.state == .estimate)
            case .hidden(let currency):
                LumenMoneyText(money: nil, currency: currency, size: surface == .lead ? .hero : .card)
            case .word(let word):
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    if let glyph = Self.attentionGlyph(content.state) {
                        Image(systemName: glyph)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(Lumen.warning)
                            .accessibilityHidden(true)
                    }
                    Text(verbatim: word)
                        .font(VeyrandiTypography.font(surface == .lead ? .stateWordLead : .stateWord))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            case .placeholder:
                LumenPlaceholder(
                    width: min(figureLine * 4, 260), height: surface == .lead ? figureLine : figureLine * 0.65)
            }
        }

        /// A state that asks the person to act shows a warning mark before its word; a calm state shows the word only.
        private static func attentionGlyph(_ state: DifferenceCardContent.State) -> String? {
            switch state {
            case .error: "exclamationmark.triangle.fill"
            case .incomplete: "exclamationmark.circle.fill"
            case .values, .estimate, .empty, .future, .loading: nil
            }
        }

        /// The summary text while it loads: lines of the sentence width with the loading band.
        private var loadingText: some View {
            VStack(alignment: .leading, spacing: 9) {
                ForEach([1.0, 0.86, 0.6], id: \.self) { fraction in
                    Color.clear.frame(height: sentenceLine)
                        .overlay(alignment: .leading) {
                            GeometryReader { proxy in
                                LumenPlaceholder(width: proxy.size.width * fraction, height: sentenceLine)
                            }
                        }
                }
            }
        }

        // MARK: Income and spending

        /// The month totals, only when they are complete, the amounts show, and one side is not zero.
        private var flow: NativeOverviewHeroFlow.Totals? { Self.flow(of: snapshot, hidden: hidden) }

        /// The Cash flow readout repeats the month totals only when the hero cannot show them.
        static func showsFlow(of snapshot: NativeOverviewSnapshot, hidden: Bool) -> Bool {
            flow(of: snapshot, hidden: hidden) != nil
        }

        private static func flow(
            of snapshot: NativeOverviewSnapshot, hidden: Bool
        ) -> NativeOverviewHeroFlow.Totals? {
            guard !hidden, let report = snapshot.report.value, report.flowTotalsComplete,
                let income = OverviewPresentation.money(report.totals.income),
                let spending = OverviewPresentation.money(report.totals.netSpending),
                !(income.amount.isZero && spending.amount.isZero),
                !spending.amount.isNegative
            else { return nil }
            return NativeOverviewHeroFlow.Totals(
                income: income, spending: spending,
                incomeEstimated: snapshot.overviewEstimate(report.totals.income),
                spendingEstimated: snapshot.overviewEstimate(report.totals.netSpending))
        }
    }

    /// The income and spending of the hero. The bar shows the ratio; the names show under it. A press and hold on the
    /// bar, or a sentence without the amounts, shows the exact amounts. The rail shows today's place in a period in
    /// progress. A tap opens the detail, as the summary does.
    private struct NativeOverviewHeroFlow: View {
        /// The complete month totals that the bar shows.
        struct Totals {
            let income: Money
            let spending: Money
            let incomeEstimated: Bool
            let spendingEstimated: Bool
            var incomeShare: Double {
                let sum = OverviewPresentation.geometry(income) + OverviewPresentation.geometry(spending)
                return sum > 0 ? OverviewPresentation.geometry(income) / sum : 0
            }
        }

        let flow: Totals
        let query: NativeOverviewQuery
        /// The sentence does not give the amounts, so they always show.
        let amounts: Bool
        let onOpen: () -> Void
        /// A press and hold on the bar shows the exact amounts until the finger lifts.
        @State private var held = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .caption) private var legendDot: CGFloat = 7

        /// Today's day and the day count of the period, only while the period contains today. A date count only.
        static func periodDay(of query: NativeOverviewQuery) -> (day: Int, days: Int)? {
            let period = query.period
            let days = period.start.days(to: period.end) + 1
            guard period.contains(query.today), days > 1 else { return nil }
            return (period.start.days(to: query.today) + 1, days)
        }

        var body: some View {
            let reveals = amounts || held
            return VStack(alignment: .leading, spacing: 10) {
                LumenHeroSplitBar(incomeShare: flow.incomeShare, refill: query.period)
                if textSize.isAccessibilitySize {
                    // At an accessibility text size the stacked amounts are tall, and the sentence above already
                    // says them, so only the names show; a sentence without them shows the amounts.
                    if amounts { flowAmounts(flow) } else { flowLegend }
                } else {
                    ZStack(alignment: .topLeading) {
                        flowAmounts(flow).opacity(reveals ? 1 : 0)
                        flowLegend.opacity(reveals ? 0 : 1)
                    }
                    .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: reveals)
                }
                if let day = Self.periodDay(of: query) {
                    monthRail(day)
                }
            }
            .contentShape(Rectangle())
            // A tap before the long press keeps the page scroll free when a swipe starts on the bar.
            .onTapGesture { onOpen() }
            .onLongPressGesture(minimumDuration: 0.25) {
                held = true
            } onPressingChanged: { pressing in
                if !pressing { held = false }
            }
            .nativeResultHaptic(.selection, when: held)
            // The summary button already speaks the totals; this area repeats them for sight and touch only.
            .accessibilityHidden(true)
        }

        /// The names of the two parts of the bar, at its two ends.
        private var flowLegend: some View {
            HStack {
                legendItem("Income", color: Lumen.income)
                Spacer(minLength: 12)
                legendItem("Spent", color: LumenHeroInk.spending(contrast))
            }
        }

        private func legendItem(_ label: LocalizedStringKey, color: Color) -> some View {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: legendDot, height: legendDot)
                Text(label, bundle: .module).font(.subheadline.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func flowAmounts(_ flow: Totals) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    flowSide(.income, money: flow.income, estimated: flow.incomeEstimated)
                    Spacer(minLength: 12)
                    flowSide(.spending, money: flow.spending, estimated: flow.spendingEstimated)
                }
                VStack(alignment: .leading, spacing: 6) {
                    flowSide(.income, money: flow.income, estimated: flow.incomeEstimated)
                    flowSide(.spending, money: flow.spending, estimated: flow.spendingEstimated)
                }
            }
        }

        /// The name and the amount of one part. At an accessibility text size the amount goes under the name, so the
        /// figure keeps its full width.
        private func flowSide(_ side: LumenHeroSide, money: Money, estimated: Bool) -> some View {
            let name = HStack(alignment: .firstTextBaseline, spacing: 6) {
                Circle()
                    .fill(side == .income ? Lumen.income : LumenHeroInk.spending(contrast))
                    .frame(width: legendDot, height: legendDot)
                Text(side == .income ? "Income" : "Spent", bundle: .module)
                    .font(.subheadline.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
            }
            let amount = LumenMoneyText(money: money, size: .row, estimated: estimated)
            return Group {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        name
                        amount
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        name
                        amount
                    }
                }
            }
        }

        private func monthRail(_ day: (day: Int, days: Int)) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    LumenHeroMonthRail(fraction: Double(day.day) / Double(day.days))
                    dayText(day).fixedSize()
                }
                VStack(alignment: .leading, spacing: 6) {
                    LumenHeroMonthRail(fraction: Double(day.day) / Double(day.days))
                    dayText(day)
                }
            }
        }

        private func dayText(_ day: (day: Int, days: Int)) -> some View {
            Text("Day \(day.day) of \(day.days)", bundle: .module)
                .font(.caption.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(Lumen.secondaryInk)
        }
    }

    /// The lead plate: a frosted material with a sheen on its edge over the Lumen light. Reduce Transparency and
    /// Increase Contrast make it the opaque card. A hero in the page flow sits on the card of its block.
    private struct HeroSurface: ViewModifier {
        let lead: Bool
        let opaque: Bool

        func body(content: Content) -> some View {
            if lead {
                let shape = RoundedRectangle(cornerRadius: NativeOverviewHero.plateRadius, style: .continuous)
                content
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        if opaque {
                            shape.fill(Lumen.card)
                        } else {
                            shape.fill(.regularMaterial)
                                .overlay(shape.fill(Lumen.card.opacity(0.45)))
                        }
                    }
                    .overlay { NativeOverviewHeroSheen(cornerRadius: NativeOverviewHero.plateRadius) }
                    .lumenPlateShadow()
            } else {
                content
            }
        }
    }

    /// Reads the tilt in its own view, so a tilt redraws only the edge.
    private struct NativeOverviewHeroSheen: View {
        let cornerRadius: CGFloat
        @Environment(LumenTilt.self) private var tilt: LumenTilt?

        var body: some View {
            LumenSheen(tilt: tilt?.value ?? .zero, cornerRadius: cornerRadius)
        }
    }
#endif
