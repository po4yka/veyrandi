#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewHero: View {
        let summary: DifferenceSummary
        let snapshot: NativeOverviewSnapshot?
        let surface: DifferenceCardSurface
        let simple: Bool
        let onIntent: (DifferenceCardIntent) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .caption) private var captionLine: CGFloat = 14
        @ScaledMetric(relativeTo: .largeTitle) private var figureLine: CGFloat = 60
        @ScaledMetric(relativeTo: .title3) private var sentenceLine: CGFloat = 18

        @State private var importing = false
        @Environment(\.horizontalSizeClass) private var widthClass

        private var open: Bool { surface == .lead && !textSize.isAccessibilitySize }

        var body: some View {
            let content = DifferenceCardContent(summary: summary, locale: locale)
            VStack(alignment: .leading, spacing: 16) {
                if surface == .page {
                    Button {
                        onIntent(.openDetail)
                    } label: {
                        LumenCardHeader(title: "Cash flow")
                    }
                    .buttonStyle(.plain)
                }
                if open { openBody(content) } else { stackBody(content) }
                if let action = content.action, writable || action.intent != .addTransaction {
                    Button {
                        onIntent(action.intent)
                    } label: {
                        Label {
                            Text(verbatim: action.title)
                        } icon: {
                            content.image(action.glyph)
                        }
                        .font(Font.allo(.body, weight: .medium))
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                    if content.state == .empty, action.intent == .addTransaction, writable {
                        Button {
                            importing = true
                        } label: {
                            Text.shell("Import a bank file")
                        }
                        .buttonStyle(.actionCapsule)
                        .nativeWriteControl()
                        .accessibilityIdentifier("native.overview.import")
                    }
                }
            }
            .sheet(isPresented: $importing) { NativeBankImportSheet().nativeLargeFormSheet() }
            .modifier(HeroSurface(lead: surface == .lead))
            .transaction(value: summary.isHidden) { transaction in
                transaction.animation = summary.isHidden || reduceMotion ? nil : Motion.fade
            }
            .transaction { transaction in
                if reduceMotion { transaction.animation = nil }
            }
        }

    }

    extension NativeOverviewHero {
        fileprivate func openBody(_ content: DifferenceCardContent) -> some View {
            VStack(alignment: .leading, spacing: 14) {
                let layout =
                    widthClass == .regular && textSize < .xxLarge
                    ? AnyLayout(HStackLayout(alignment: .center, spacing: 24))
                    : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                layout {
                    summaryButton(content) {
                        VStack(alignment: .leading, spacing: 2) {
                            caption(content)
                            figure(content).frame(minHeight: figureLine * 1.25)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if !simple && !hidden && (flow != nil || content.state == .loading) {
                        NativeOverviewHeroFlow(
                            flow: content.state == .loading ? nil : flow, period: snapshot?.query.period,
                            mood: content.lumenMood,
                            amounts: showsFlowValues(content) || showsAmounts(content),
                            onOpen: { onIntent(.openDetail) }
                        )
                        .frame(maxWidth: 580)
                    }
                }
                if !simple || hidden || [.loading, .future, .incomplete, .error].contains(content.state) {
                    text(content)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                        .onTapGesture { onIntent(.openDetail) }
                        .contextMenu { menu(content) }
                        .accessibilityHidden(true)
                }
            }
        }

        fileprivate func stackBody(_ content: DifferenceCardContent) -> some View {
            VStack(alignment: .leading, spacing: 14) {
                summaryButton(content) {
                    VStack(alignment: .leading, spacing: 10) {
                        caption(content)
                        figure(content)
                        if (flow == nil && content.state != .empty) || content.state == .incomplete {
                            text(content)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if !simple, content.state == .loading || flow != nil {
                    NativeOverviewHeroFlow(
                        flow: content.state == .loading ? nil : flow, period: snapshot?.query.period,
                        mood: content.lumenMood,
                        amounts: textSize.isAccessibilitySize || surface == .page || showsAmounts(content),
                        onOpen: { onIntent(.openDetail) }
                    )
                    .transition(.opacity)
                }
            }
        }

        private func showsFlowValues(_ content: DifferenceCardContent) -> Bool {
            guard open, !simple, !hidden, flow != nil, case .flow(.some, .some) = content.sentences.first else {
                return false
            }
            return true
        }

        private func showsAmounts(_ content: DifferenceCardContent) -> Bool {
            !content.sentences.contains {
                switch $0 {
                case .flow, .lifeFlow: true
                default: false
                }
            }
        }

        private func summaryButton(
            _ content: DifferenceCardContent, @ViewBuilder label: () -> some View
        ) -> some View {
            Button {
                onIntent(.openDetail)
            } label: {
                label().contentShape(Rectangle())
            }
            .buttonStyle(.lumenPress)
            .accessibilityIdentifier("summary.difference")
            .accessibilityLabel(
                Text(
                    verbatim: simple && !hidden && (content.state == .values || content.state == .estimate)
                        ? content.accessibilityHeading : content.accessibilityLabel)
            )
            .accessibilityValue(Text(verbatim: surface == .lead ? dayCount ?? "" : ""))
            .accessibilityActions {
                ForEach(content.menu, id: \.self) { item in
                    Button {
                        onIntent(item.intent)
                    } label: {
                        Text(verbatim: item.title)
                    }
                }
            }
            .contextMenu { menu(content) }
        }

        private func menu(_ content: DifferenceCardContent) -> some View {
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

        private var dayCount: String? {
            guard let query = snapshot?.query else { return nil }
            let days = query.period.start.days(to: query.period.end) + 1
            guard query.period.contains(query.today), days > 1 else { return nil }
            let day = query.period.start.days(to: query.today) + 1
            return Localizer(locale: locale)("Day \(day) of \(days)")
        }

        @ViewBuilder private func caption(_ content: DifferenceCardContent) -> some View {
            if content.state == .loading {
                LumenPlaceholder(width: min(captionLine * 11, 200), height: captionLine)
            } else {
                HStack {
                    if surface == .lead {
                        content.leadCaption(day: dayCount)
                    } else {
                        content.captionText
                    }
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
                        .accessibilityHidden(true)
                }
            }
        }

        private func figure(_ content: DifferenceCardContent) -> some View {
            figureContent(content)
                .id(content.motionIdentity)
                .transition(.opacity)
                .frostOnShow(hidden: hidden)
                .transaction(value: snapshot?.query.period) { $0.animation = nil }
                .animation(reduceMotion ? nil : Motion.settle(), value: content.hero)
                .lumenHeroFigureRoll(trigger: snapshot?.query.period)
        }

        @ViewBuilder private func text(_ content: DifferenceCardContent) -> some View {
            if content.state == .loading {
                loadingText
            } else {
                let paired = showsFlowValues(content)
                if !paired || content.sentences.count > 1 {
                    DifferenceCardText(
                        content: content, size: surface == .lead ? .lead : .card, showsFlowSeparately: paired)
                }
            }
        }

    }

    extension NativeOverviewHero {
        @ViewBuilder private func figureContent(_ content: DifferenceCardContent) -> some View {
            switch content.hero {
            case .value(let money):
                LumenMoneyText(
                    money: money, size: surface == .lead ? .hero : .card, signed: true,
                    estimated: content.state == .estimate)
            case .time(let value):
                LumenMoneyText(money: nil, size: surface == .lead ? .hero : .card, time: value.text)
            case .hidden(let currency):
                LumenMoneyText(money: nil, currency: currency, size: surface == .lead ? .hero : .card)
            case .word(let word):
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    if let glyph = Self.attentionGlyph(content.state) {
                        Image(systemName: glyph)
                            .font(Font.allo(.body, weight: .medium))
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

        private static func attentionGlyph(_ state: DifferenceCardContent.State) -> String? {
            switch state {
            case .error: "exclamationmark.triangle.fill"
            case .incomplete: "exclamationmark.circle.fill"
            case .values, .estimate, .empty, .future, .loading: nil
            }
        }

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

        private var flow: NativeOverviewHeroTotals? {
            guard let snapshot, case let .loaded(totals) = summary.phase else { return nil }
            return Self.flow(of: snapshot, hidden: hidden, life: totals.life)
        }

        static func showsFlow(of snapshot: NativeOverviewSnapshot, hidden: Bool, life: DifferenceTotals.Life?) -> Bool {
            flow(of: snapshot, hidden: hidden, life: life) != nil
        }

        static func flow(
            of snapshot: NativeOverviewSnapshot, hidden: Bool, life: DifferenceTotals.Life?
        ) -> NativeOverviewHeroTotals? {
            guard !hidden, let report = snapshot.report.value, report.flowTotalsComplete,
                let income = OverviewPresentation.money(report.totals.income),
                let spending = OverviewPresentation.money(report.totals.netSpending)
            else { return nil }
            let incomeWeight: Double
            let spendingWeight: Double
            let parts: [LumenHeroPart]
            if let life {
                guard life.difference != nil, let earned = life.income, let spent = life.expense,
                    let earnedWeight = OverviewChartGeometry.number(earned.hours),
                    let spentWeight = OverviewChartGeometry.number(spent.hours)
                else { return nil }
                incomeWeight = earnedWeight
                spendingWeight = spentWeight
                parts = timeParts(life, categories: snapshot.categories, spending: spentWeight)
            } else {
                incomeWeight = OverviewPresentation.geometry(income)
                spendingWeight = OverviewPresentation.geometry(spending)
                let categories = NativeOverviewProjection.chartCategoriesIfAvailable(snapshot.categories) ?? []
                parts =
                    categories.allSatisfy { $0.percent != nil }
                    ? categories.map { LumenHeroPart(fraction: $0.fraction, color: OverviewColors.category($0)) } : []
            }
            guard spendingWeight >= 0, incomeWeight > 0 || spendingWeight > 0 else { return nil }
            return NativeOverviewHeroTotals(
                income: income, spending: spending,
                incomeEstimated: snapshot.incomeEstimated,
                spendingEstimated: snapshot.expenseEstimated,
                spent: parts, life: life, incomeWeight: incomeWeight, spendingWeight: spendingWeight)
        }

        private static func timeParts(
            _ life: DifferenceTotals.Life, categories: [NativeOverviewCategory], spending: Double
        ) -> [LumenHeroPart] {
            guard spending > 0 else { return [] }
            var parts: [LumenHeroPart] = []
            for category in categories {
                guard let hours = life.categoryHours[category.categoryID], !hours.isNegative,
                    let weight = OverviewChartGeometry.number(hours)
                else { return [] }
                parts.append(.init(fraction: weight / spending, color: OverviewColors.category(category)))
            }
            parts.sort { $0.fraction > $1.fraction }
            guard parts.count > 5 else { return parts }
            let other = parts.dropFirst(4).reduce(0) { $0 + $1.fraction }
            return Array(parts.prefix(4)) + [.init(fraction: other, color: OverviewColors.category(nil))]
        }
    }

    private struct HeroSurface: ViewModifier {
        let lead: Bool

        func body(content: Content) -> some View {
            if lead {
                content
                    .padding(.horizontal, 4).padding(.bottom, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lumenHeroHandOff()
            } else {
                content
            }
        }
    }
#endif
