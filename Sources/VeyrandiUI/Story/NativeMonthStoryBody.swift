#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeMonthStoryHours: Hashable, Sendable, FigureModel {
        let income: ExactRational?
        let spending: ExactRational?
        let categories: [EntityID<VeyrandiCore.Category>?: ExactRational]
        let weeks: [Int: ExactRational]

        init(story: NativeMonthStory, parts: NativeLifeTimeReportParts, basis: FigureBasis) {
            let flow = basis.flow(parts.parts)
            income = parts.incomeComplete ? flow.income : nil
            spending = parts.expenseComplete ? flow.expense : nil
            categories = parts.expenseComplete ? flow.categories : [:]
            var weeks: [Int: ExactRational] = [:]
            for week in story.weeks where week.covered && parts.expenseComplete {
                let inWeek = parts.parts.filter { $0.kind != .income && week.dates.contains($0.date) }
                weeks[week.firstDay] = basis.flow(inWeek).expense
            }
            self.weeks = weeks
        }

        func busiest(_ story: NativeMonthStory) throws -> NativeMonthStory.Week? {
            var best: (week: NativeMonthStory.Week, hours: ExactRational)?
            for week in story.weeks where week.covered {
                guard let value = weeks[week.firstDay], value.isPositive else { continue }
                guard let current = best else {
                    best = (week, value)
                    continue
                }
                let order = try value.compared(to: current.hours)
                let more = try week.spending.value.compared(to: current.week.spending.value) == .orderedDescending
                if order == .orderedDescending || (order == .orderedSame && more) { best = (week, value) }
            }
            return best?.week
        }
    }

    struct NativeMonthStoryLife: Hashable {
        let parts: NativeLifeTimeReportParts
        let estimated: Bool
        var incomeEstimated = false
        var hours: NativeMonthStoryHours?
    }

    struct NativeStoryBody: View {
        let story: NativeMonthStory
        var life: NativeMonthStoryLife?
        @Environment(\.locale) private var locale
        @Environment(\.nativeAnalytics) private var analytics
        @Figures private var figures
        @Environment(ShellState.self) private var shell: ShellState?

        private var localizer: Localizer { Localizer(locale: locale) }

        private var flowTimes: [(shown: String, spoken: String)]? { flowFigures?.map(\.text) }

        private var flowFigures: [FigureTime]? {
            life?.hours.flatMap {
                figures.times([
                    FigureEntry(
                        hours: $0.income, money: story.income.value, as: .income,
                        estimated: life?.incomeEstimated == true || OverviewPresentation.wasRounded(story.income)),
                    FigureEntry(
                        hours: $0.spending, money: story.spending.value, as: .level,
                        estimated: spendingEstimated(story.spending)),
                ])
            }
        }

        private var flowTime: NativeStoryFlowTime? {
            guard let hours = life?.hours, let income = hours.income, let spending = hours.spending,
                let texts = flowTimes, texts.count == 2
            else { return nil }
            return NativeStoryFlowTime(income: income, spending: spending, spoken: (texts[0].spoken, texts[1].spoken))
        }

        private var weekHours: [Int: (hours: ExactRational, spoken: String)]? {
            guard let hours = life?.hours?.weeks, let times = weekTimes else { return nil }
            return times.reduce(into: [:]) { result, entry in
                if let value = hours[entry.key] { result[entry.key] = (value, entry.value.spoken) }
            }
        }

        private func categoryTime(_ top: NativeOverviewCategory) -> (shown: String, spoken: String)? {
            life?.hours.flatMap { hours in
                figures.text(
                    FigureEntry(
                        hours: hours.categories[top.categoryID], money: top.amount.value, as: .level,
                        estimated: top.isEstimated))
            }
        }

        private var timeCategories: [NativeOverviewCategory]? {
            guard let hours = life?.hours,
                let ranked = figures.ranked(
                    story.categories, hours: story.categories.map { hours.categories[$0.categoryID] })
            else { return nil }
            let shares = ranked.map(\.category)
            return shares.allSatisfy { $0.compactPercent != nil } ? shares : nil
        }

        private var weekTimes: [Int: (shown: String, spoken: String)]? {
            let covered = story.weeks.filter(\.covered)
            guard let weeks = life?.hours?.weeks, weeks.count == covered.count else { return nil }
            return figures.texts(
                covered.map {
                    FigureEntry(
                        hours: weeks[$0.firstDay], money: $0.spending.value, as: .level,
                        estimated: spendingEstimated($0.spending))
                }
            ).map { Dictionary(uniqueKeysWithValues: zip(covered.map(\.firstDay), $0)) }
        }

        private func spendingEstimated(_ quantity: ExactQuantity) -> Bool {
            life?.estimated == true || OverviewPresentation.wasRounded(quantity)
        }

        private var busiestWeek: NativeMonthStory.Week? {
            guard let hours = life?.hours, weekTimes != nil else { return story.busiestWeek }
            do {
                return try hours.busiest(story)
            } catch {
                NativeFailureLog.record("story busiest week", error)
                return nil
            }
        }

        private func span(
            _ quantity: ExactQuantity, estimated: Bool, time: (shown: String, spoken: String)? = nil
        ) -> Text {
            if let time { return Text(verbatim: time.shown).foregroundStyle(Color.primary).monospacedDigit() }
            guard let money = OverviewPresentation.money(quantity) else { return Text.shell("Unavailable") }
            return Text(verbatim: NativeAnalyticsText.amount(money, estimated: estimated, locale: locale))
                .foregroundStyle(Color.primary).monospacedDigit()
        }

        private var incomeEstimated: Bool {
            life?.incomeEstimated == true || OverviewPresentation.wasRounded(story.income)
        }

        var body: some View {
            flow
            if let cost { lifeSection(cost) }
            let time = timeCategories
            if let top = (time ?? story.categories).first,
                let percent = top.compactPercent.flatMap({ Int($0.canonicalString) })
            {
                category(top, percent: percent, among: time ?? story.categories, inTime: time != nil)
            }
            if let week = busiestWeek { busiest(week) }
            if story.daysLeft > 0 { coverage }
            sources
        }

        private var coverage: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text.shell("\(story.daysLeft) days left, so the month is incomplete.")
                    .modifier(NativeStoryParagraph())
                NativeStoryCoverageTrack(covered: story.coveredDays, total: story.monthDays)
            }
        }

        private var sources: some View {
            VStack(spacing: 0) {
                LabeledContent {
                    Text.shell("\(story.coveredDays) of \(story.monthDays) days").monospacedDigit().foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Days covered")
                }
                .padding(.vertical, 8)
                .accessibilityIdentifier("native.story.daysCovered")
                if let week = busiestWeek {
                    Divider()
                    NavigationLink {
                        NativeOverviewSourceRecords(eventIDs: week.records, title: "Operations")
                    } label: {
                        LabeledContent {
                            span(
                                week.spending, estimated: spendingEstimated(week.spending),
                                time: weekTimes?[week.firstDay])
                        } label: {
                            Text.shell("Week you spent the most")
                        }
                        .padding(.vertical, 8)
                    }
                    .accessibilityIdentifier("native.story.busiestWeek")
                }
                Divider()
                Button {
                    analytics?.selectMonth(starting: story.period.start)
                    shell?.open(.analytics(.cashFlow))
                } label: {
                    Text.shell("Cash flow").frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.story.cashFlow")
            }
            .foregroundStyle(.primary)
        }

        private var cost: FigureWords? {
            guard let hours = life?.hours?.spending, hours.isPositive else { return nil }
            return figures.life(
                FigureEntry(
                    hours: hours, money: story.spending.value, as: .level, estimated: life?.estimated == true))
        }

        private func lifeSection(_ spent: FigureWords) -> some View {
            let question = localizer("Was it worth the time?")
            var styled = AttributedString(localizer("You spent \(spent.shown).") + " " + question)
            if let range = styled.range(of: spent.shown) { styled[range].foregroundColor = Color.primary }
            return Text(styled).monospacedDigit().modifier(NativeStoryParagraph())
                .accessibilityLabel(localizer("You spent \(spent.spoken).") + " " + question)
                .accessibilityIdentifier("native.story.lifeTime")
        }
    }

    extension NativeStoryBody {
        @ViewBuilder private var flowSentence: some View {
            if let times = flowFigures, times.count == 2 {
                let (earned, spent) = (emphasis(times[0].phrase.shown), emphasis(times[1].phrase.shown))
                Text(
                    "You earned the equivalent of \(earned) and spent \(spent).",
                    bundle: Bundle.veyrandiUI
                )
                .accessibilityLabel(Self.flowLabel(times, locale: locale))
            } else {
                let earned = span(story.income, estimated: incomeEstimated)
                let spent = span(story.spending, estimated: spendingEstimated(story.spending))
                Text(
                    "You earned \(earned) and spent \(spent).",
                    bundle: Bundle.veyrandiUI)
            }
        }

        static func flowLabel(_ times: [FigureTime], locale: Locale) -> String {
            let (earned, spent) = (times[0].phrase.spoken, times[1].phrase.spoken)
            return Localizer(locale: locale)("You earned the equivalent of \(earned) and spent \(spent).")
        }

        private func emphasis(_ text: String) -> Text {
            Text(verbatim: text).foregroundStyle(Color.primary).monospacedDigit()
        }

        private var flow: some View {
            VStack(alignment: .leading, spacing: 12) {
                flowSentence.modifier(NativeStoryParagraph()).accessibilityIdentifier("native.story.flow")
                NativeStoryFlowTracks(story: story, time: flowTime)
                NativeStorySourceRow(
                    title: Text.shell("Income"), count: story.incomeRecords, amount: story.income,
                    estimated: incomeEstimated, time: flowTimes?.first)
                NativeStorySourceRow(
                    title: Text.shell("Spent"), count: story.spendingRecords, amount: story.spending,
                    estimated: spendingEstimated(story.spending), time: flowTimes?.last)
            }
        }

        private func category(
            _ top: NativeOverviewCategory, percent: Int, among categories: [NativeOverviewCategory], inTime: Bool
        ) -> some View {
            let kind: SummaryChip.Kind =
                top.categoryID.map { .category($0, color: OverviewColors.category(top)) } ?? .uncategorized
            let chip = SummaryChip(
                kind: kind, name: top.name ?? localizer("No category"), glyph: top.icon?.rawValue)
            return VStack(alignment: .leading, spacing: 12) {
                SummarySentence(chip: chip, trailing: ":", size: .lead) { chipText in
                    let share = Text(
                        verbatim: OverviewPresentation.percentage(Decimal(percent), locale: locale, digits: 0...0)
                    ).foregroundStyle(Color.primary)
                    let amount = span(top.amount, estimated: top.isEstimated, time: inTime ? categoryTime(top) : nil)
                    return Text(
                        "\(share) of the spending went to \(chipText): \(amount).",
                        bundle: Bundle.veyrandiUI)
                }
                NativeStoryShareStrip(categories: Array(categories.prefix(5)), locale: locale)
                NativeStorySourceRow(
                    title: Text(verbatim: top.name ?? localizer("No category")),
                    count: top.eventIDs.count, amount: top.amount, estimated: top.isEstimated,
                    time: inTime ? categoryTime(top) : nil)
            }
        }

        private func weekSpan(_ week: NativeMonthStory.Week) -> Text {
            span(week.spending, estimated: spendingEstimated(week.spending), time: weekTimes?[week.firstDay])
        }

        private func busiest(_ week: NativeMonthStory.Week) -> some View {
            VStack(alignment: .leading, spacing: 12) {
                Text(
                    "The busiest week was days \(week.firstDay) to \(week.lastDay), with \(weekSpan(week)).",
                    bundle: Bundle.veyrandiUI
                )
                .modifier(NativeStoryParagraph())
                NativeStoryWeekColumns(weeks: story.weeks, locale: locale, times: weekHours)
                NativeStoryWeekSources(weeks: story.weeks, times: weekTimes, estimated: spendingEstimated)
            }
        }
    }

    private struct NativeStoryParagraph: ViewModifier {
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .title2) private var scale: CGFloat = 1

        func body(content: Content) -> some View {
            content.tracking(VeyrandiTypography.tracking(.summary, scale: scale, locale: locale))
                .font(VeyrandiTypography.font(.summary)).foregroundStyle(Lumen.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    struct NativeStorySourceRow: View {
        let title: Text
        let count: Int
        let amount: ExactQuantity
        var estimated = false
        var time: (shown: String, spoken: String)?

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    title
                    Text.shell("\(count) records").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                Spacer()
                OverviewAmount(money: OverviewPresentation.money(amount), estimated: estimated, time: time)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private struct NativeStoryWeekSources: View {
        let weeks: [NativeMonthStory.Week]
        let times: [Int: (shown: String, spoken: String)]?
        let estimated: (ExactQuantity) -> Bool
        var body: some View {
            ForEach(weeks.filter(\.covered), id: \.firstDay) { week in
                HStack {
                    Text.shell("Days \(week.firstDay) to \(week.lastDay)")
                    Spacer()
                    OverviewAmount(
                        money: OverviewPresentation.money(week.spending), estimated: estimated(week.spending),
                        time: times?[week.firstDay])
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
#endif
