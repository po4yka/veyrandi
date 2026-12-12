#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewTile: View {
        let kind: DashboardBlockKind
        let snapshot: NativeOverviewSnapshot
        @Environment(\.amountsHidden) var hidden
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.locale) var locale
        @Environment(\.dynamicTypeSize) var dynamicTypeSize
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) var reduceMotion
        @Environment(\.layoutDirection) var layoutDirection
        @Figures var figures
        @State var pressed = false
        @State var addingGoal = false
        @Environment(\.nativeBookWritable) var writable

        var body: some View {
            if kind == .goals, goal == nil {
                firstGoalAction
            } else {
                linkedTile
            }
        }

        private var linkedTile: some View {
            ZStack(alignment: .topLeading) {
                NavigationLink(value: route) {
                    Color.clear.contentShape(.rect).padding(-16)
                }
                .buttonStyle(LumenTilePressStyle(pressed: $pressed)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 10) {
                    NavigationLink(value: route) {
                        heading
                            .foregroundStyle(.primary).frame(minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(LumenTilePressStyle(pressed: $pressed))
                    .accessibilityIdentifier("native.overview.tile." + kind.overviewID)
                    content.allowsHitTesting(false)
                }
            }
            .lumenCard(padding: 16, hue: hue)
            .lumenTileMotion(pressed: pressed, hue: hue)
        }

        @ViewBuilder private var content: some View {
            VStack(alignment: .leading, spacing: 8) {
                scopeCaption
                if let emptySentence {
                    Text.shell(emptySentence).font(.body).foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    LumenMoneyText(
                        money: amount, currency: snapshot.query.reportingCurrency, size: .card,
                        signed: kind == .netWorth, estimated: estimated,
                        time: amountTime
                    )
                    .frostOnShow(hidden: hidden)
                    .animation(reduceMotion ? nil : Motion.settle(), value: amount)
                    .accessibilityIdentifier("native.overview.tile." + kind.overviewID + ".amount")
                }
                if kind == .goals, let goalTarget {
                    targetReadout(goalTarget, time: goalTimes?[1])
                }
                if !hidden, emptySentence == nil {
                    summary
                }
                if emptySentence == nil {
                    Spacer(minLength: 4)
                    chartRow
                    if !hidden { legend }
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }

        @ViewBuilder private var scopeCaption: some View {
            Group {
                switch kind {
                case .week, .topSpending:
                    Text(verbatim: OverviewPresentation.period(weekPeriod, locale: locale))
                case .netWorth:
                    if let date = NativeFinancialDay.display(snapshot.query.period.start) {
                        Text.shell("Change in \(date.formatted(.dateTime.locale(locale).month(.abbreviated).year()))")
                    }
                case .liabilities, .assets:
                    if let date = NativeFinancialDay.display(snapshot.capital.asOf) {
                        Text(date, format: .dateTime.day().month().year())
                    }
                case .goals: EmptyView()
                default: Text.shell("Overview")
                }
            }
            .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
        }

        private var weekPeriod: FinancialDateRange {
            let period = snapshot.week.period
            guard snapshot.query.today >= period.start else { return period }
            return FinancialDateRange.ifValid(start: period.start, end: min(period.end, snapshot.query.today)) ?? period
        }

        var amount: Money? {
            switch kind {
            case .week: OverviewPresentation.money(snapshot.week.total)
            case .topSpending:
                topSpending.flatMap { $0.category.complete ? OverviewPresentation.money($0.category.amount) : nil }
            case .netWorth: snapshot.capital.monthChange
            case .liabilities: snapshot.capital.liabilityTotal
            case .assets: snapshot.capital.assetTotal
            case .goals: OverviewPresentation.money(completeGoal?.value?.funded)
            default: nil
            }
        }

        @ViewBuilder private var summary: some View {
            switch kind {
            case .week:
                delta(
                    "vs. same days last week", money: OverviewPresentation.money(snapshot.week.change),
                    estimated: snapshot.week.isEstimated, upIsGood: false, time: weekChangeTime)
            case .netWorth:
                VStack(alignment: .leading, spacing: 4) {
                    delta("Cash flow", money: snapshot.capital.cashFlow, estimated: snapshot.capital.isEstimated)
                    delta(
                        "Valuation change", money: snapshot.capital.valuationChange,
                        estimated: snapshot.capital.isEstimated)
                }
            case .liabilities:
                if let change = snapshot.capital.liabilityChange {
                    liabilityChange(change)
                }
                if let next = nextDebtPayment, let date = NativeFinancialDay.display(next.date) {
                    let time = figures.text(next.amount, on: snapshot.query.today, as: .cost)
                    let amount = time?.shown ?? Localizer(locale: locale).money(next.amount)
                    let day = date.formatted(.dateTime.locale(locale).day().month())
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Image(systemName: "calendar").foregroundStyle(Lumen.tint(palette))
                            .accessibilityHidden(true)
                        Text.shell("Next payment \(amount) on \(day)")
                            .foregroundStyle(OverviewColors.secondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityLabel(Text.shell("Next payment \(time?.spoken ?? amount) on \(day)"))
                            .accessibilityIdentifier("native.overview.tile.liabilities.next")
                    }
                    .font(.caption)
                }
            default: EmptyView()
            }
        }

        @ViewBuilder private var legend: some View {
            switch kind {
            case .week, .topSpending, .netWorth, .liabilities, .goals: EmptyView()
            case .assets where snapshot.capital.assets.contains { $0.compactPercent == nil }:
                Text.shell("Shares are not shown: a value is unavailable.")
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            case .assets:
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(snapshot.capital.assets.prefix(3).enumerated()), id: \.element.id) { index, asset in
                        LumenTileLegendRow(
                            color: NativeOverviewTileChart.assetColor(index, palette: palette), name: asset.name,
                            percent: OverviewPresentation.percentage(
                                asset.compactPercent, locale: locale, compact: true))
                    }
                }
            default:
                if let date = NativeFinancialDay.display(snapshot.query.today) {
                    Text(date, format: .dateTime.day().month()).font(.caption).foregroundStyle(
                        OverviewColors.secondaryLabel)
                }
            }
        }

        private var route: ShellRoute {
            switch kind {
            case .week: ledger.spaceID.overviewRoute(.days(.week))
            case .topSpending: ledger.spaceID.overviewRoute(.categories(.week))
            case .netWorth: ledger.spaceID.overviewRoute(.capitalHistory)
            case .liabilities: ledger.spaceID.overviewRoute(.positions(liabilities: true))
            case .assets: ledger.spaceID.overviewRoute(.positions(liabilities: false))
            case .goals:
                goal.map { .goal(root: .overview, spaceID: ledger.spaceID.rawValue, goalID: $0.goalID.rawValue) }
                    ?? ledger.spaceID.overviewRoute(.emptyOwner(.goals))
            default: ledger.spaceID.overviewRoute(.emptyOwner(kind))
            }
        }
    }

    extension NativeOverviewTile {
        typealias WeekTimes = (
            total: (shown: String, spoken: String), change: (hours: ExactRational, shown: String, spoken: String)?
        )

        static func weekTimes(
            _ current: NativeLifeTimeFlow?, _ previous: NativeLifeTimeFlow?, total spent: ExactRational?,
            change money: ExactRational?, figures: FigureRenderer
        ) -> WeekTimes? {
            let total = FigureEntry(hours: current?.expense, money: spent, as: .level)
            guard let money else { return figures.text(total).map { ($0, nil) } }
            let change = NativeLifeTime.difference(current?.expense, previous?.expense)
            guard let change, let texts = figures.texts([total, FigureEntry(hours: change, money: money, as: .change)])
            else { return nil }
            return (texts[0], (change, texts[1].shown, texts[1].spoken))
        }

        private var weekTimes: WeekTimes? {
            guard kind == .week, snapshot.week.total != nil, let basis = figures.basis else { return nil }
            return Self.weekTimes(
                basis.expense(snapshot.week.life), basis.expense(snapshot.week.previousLife),
                total: snapshot.week.total?.value, change: snapshot.week.change?.value, figures: figures)
        }

        var weekTime: (shown: String, spoken: String)? { weekTimes?.total }

        var weekChangeTime: (hours: ExactRational, shown: String, spoken: String)? { weekTimes?.change }

        private var amountTime: (shown: String, spoken: String)? {
            switch kind {
            case .week: weekTime
            case .topSpending: topSpendingTime
            case .goals: goalTimes?[0]
            case .liabilities:
                snapshot.capital.liabilityTotal.flatMap { figures.text($0, on: snapshot.capital.asOf, as: .level) }
            default: nil
            }
        }

        var topSpending: (category: NativeOverviewCategory, time: NativeLifeTimeValue?)? {
            let money = snapshot.week.categories
            if let flow = figures.basis?.expense(snapshot.week.life),
                let top = figures.ranked(money, hours: money.map { $0.hours(in: flow.categories, among: money) })?.first
            {
                return (top.category, top.time)
            }
            return money.first.map { ($0, nil) }
        }

        var topSpendingTime: (shown: String, spoken: String)? {
            guard kind == .topSpending, let top = topSpending, let time = top.time, !top.category.isOther else {
                return nil
            }
            return figures.text(
                FigureEntry(
                    hours: time.hours, money: top.category.amount.value, as: .cost,
                    estimated: top.category.isEstimated))
        }

        private var emptySentence: LocalizedStringKey? {
            switch kind {
            case .netWorth where snapshot.capital.monthChange == nil && snapshot.capital.netWorth != nil:
                "No earlier snapshot"
            case .week where snapshot.week.days.allSatisfy(\.eventIDs.isEmpty): "No records this week"
            case .topSpending where snapshot.week.categories.isEmpty: "No spending yet"
            default: nil
            }
        }

        var hue: Color {
            switch kind {
            case .topSpending: topSpending.map { OverviewColors.category($0.category) } ?? Lumen.tint(palette)
            case .netWorth: Lumen.income
            case .liabilities: Lumen.warning
            default: Lumen.tint(palette)
            }
        }

        @ViewBuilder var chartRow: some View {
            NativeOverviewTileChart(kind: kind, snapshot: snapshot)
            if kind == .goals, !hidden {
                let percent = snapshot.firstGoal?.compactPercent
                let text = Text(verbatim: OverviewPresentation.percentage(percent, locale: locale, compact: true))
                let percentLabel = text.font(.subheadline.weight(.semibold)).monospacedDigit()
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .lastTextBaseline, spacing: 8) {
                        goalCaption.fixedSize()
                        Spacer(minLength: 0)
                        percentLabel.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        percentLabel
                        goalCaption
                    }
                }
            }
        }

        var title: String {
            kind == .goals && !hidden
                ? goal?.name ?? Localizer(locale: locale)("Savings goals")
                : Localizer(locale: locale)(String.LocalizationValue(kind.overviewKey))
        }

        private var estimated: Bool {
            switch kind {
            case .week: snapshot.week.isEstimated
            case .topSpending: topSpending?.category.isEstimated == true
            case .netWorth, .assets, .liabilities: snapshot.capital.isEstimated
            case .goals: goal?.isEstimated == true
            default: false
            }
        }

        private var nextDebtPayment: NativeDebtPaymentStep? {
            guard let read = ledger.financialRead, let plans = ledger.book?.capital.debts else { return nil }
            return NativeDebtPaymentTimeline.nextIfAvailable(of: plans, read: read, cutoff: snapshot.query.today)
        }
    }

    extension NativeOverviewTile {
        @ViewBuilder func delta(
            _ label: LocalizedStringKey, money: Money?, estimated: Bool = false, upIsGood: Bool = true,
            time: (hours: ExactRational, shown: String, spoken: String)? = nil
        ) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                if let time {
                    LumenTileDelta(
                        value: (estimated ? "≈\u{00A0}" : "") + time.shown,
                        spoken: estimated ? Localizer(locale: locale)("About \(time.spoken)") : time.spoken,
                        change: .init(negative: time.hours.isNegative, zero: time.hours.isZero, upIsGood: upIsGood))
                } else if let money {
                    LumenTileDelta(
                        value: (estimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(money, signed: true),
                        spoken: OverviewPresentation.spoken(money, estimated: estimated, locale: locale, signed: true),
                        change: .init(negative: money.isNegative, zero: money.isZero, upIsGood: upIsGood))
                } else {
                    OverviewAmount(money: money, signed: true, estimated: estimated)
                }
                Text.shell(label).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }

        @ViewBuilder func liabilityChange(_ change: NativeOverviewLiabilityChange) -> some View {
            if let date = NativeFinancialDay.display(change.basisDate) {
                let text = Localizer(locale: locale)
                let since = date.formatted(.dateTime.locale(locale).day().month().year())
                let magnitude =
                    change.amount.isNegative ? change.amount.negated() : change.amount
                let time = figures.text(
                    magnitude, on: snapshot.capital.asOf, as: .cost, estimated: change.isEstimated, phrase: true)
                let shown = time?.shown ?? (change.isEstimated ? "≈\u{00A0}" : "") + text.money(magnitude)
                let spoken =
                    time?.spoken
                    ?? (change.isEstimated
                        ? text("life.about \(text.spokenMoney(magnitude))") : text.spokenMoney(magnitude))
                let sentence = { (value: String) in
                    change.amount.isZero
                        ? text("Unchanged since \(since)")
                        : change.amount.isNegative
                            ? text("Down \(value) since \(since)") : text("Up \(value) since \(since)")
                }
                let percent = change.compactPercent.map {
                    " · " + OverviewPresentation.percentage($0, locale: locale, compact: true)
                }
                let tail = change.amount.isZero ? "" : percent ?? ""
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    LumenTileChangeGlyph(
                        change: .init(
                            negative: change.amount.isNegative, zero: change.amount.isZero, upIsGood: false))
                    Text(verbatim: sentence(shown) + tail)
                        .foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(Text(verbatim: sentence(spoken) + tail))
                        .accessibilityIdentifier("native.overview.tile.liabilities.change")
                }
                .font(.caption)
            }
        }
    }
#endif
