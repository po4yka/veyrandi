#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewTile: View {
        let kind: DashboardBlockKind
        let snapshot: NativeOverviewSnapshot
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) var dynamicTypeSize
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) var reduceMotion
        @Environment(\.layoutDirection) var layoutDirection
        @Figures private var figures
        @State var pressed = false
        private var goal: NativeOverviewGoal? {
            snapshot.firstGoal
        }

        private var completeGoal: GoalProgress.Result? {
            guard let result = goal?.progress, result.coverage == .complete else { return nil }
            return result
        }

        var body: some View {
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
                        time: kind == .week ? weekTime : topSpendingTime
                    )
                    .frostOnShow(hidden: hidden)
                    .animation(reduceMotion ? nil : Motion.settle(), value: amount)
                    .accessibilityIdentifier("native.overview.tile." + kind.overviewID + ".amount")
                }
                if kind == .goals, let goalTarget {
                    targetReadout(goalTarget)
                }
                if !hidden, emptySentence == nil {
                    summary
                }
                Spacer(minLength: 4)
                chartRow
                if !hidden, emptySentence == nil {
                    legend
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

        private var goalTarget: Money? {
            guard let goal, let owner = ledger.book?.planning.goals.first(where: { $0.id == goal.goalID }) else {
                return nil
            }
            return ledger.book?.planning.targets.first { $0.id == owner.target.id }?.definition.target
        }

        private var amount: Money? {
            switch kind {
            case .week: OverviewPresentation.money(snapshot.week.total)
            case .topSpending:
                snapshot.week.categories.first.flatMap { $0.complete ? OverviewPresentation.money($0.amount) : nil }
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
                    let amount = Localizer(locale: locale).money(next.amount)
                    let day = date.formatted(.dateTime.locale(locale).day().month())
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Image(systemName: "calendar").foregroundStyle(Lumen.tint(palette))
                            .accessibilityHidden(true)
                        Text.shell("Next payment \(amount) on \(day)")
                            .foregroundStyle(OverviewColors.secondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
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

        @ViewBuilder private var goalCaption: some View {
            if goalReached {
                Label {
                    Text.shell("Reached")
                } icon: {
                    Image(systemName: "checkmark").foregroundStyle(Lumen.income)
                }
                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text.shell("To go").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                    OverviewAmount(
                        money: OverviewPresentation.money(completeGoal?.value?.needed),
                        estimated: goal?.isEstimated == true)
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
        private var weekHours: (current: ExactRational, change: ExactRational?)? {
            guard kind == .week, snapshot.week.total != nil, let basis = figures.basis,
                let current = basis.expense(snapshot.week.life)?.expense
            else { return nil }
            guard snapshot.week.change != nil else { return (current, nil) }
            guard let change = NativeLifeTime.difference(current, basis.expense(snapshot.week.previousLife)?.expense)
            else { return nil }
            return (current, change)
        }

        var weekTime: (shown: String, spoken: String)? {
            weekHours.flatMap { figures.text(NativeFigure(.hours($0.current), as: .cost)) }
        }

        var weekChangeTime: (hours: ExactRational, shown: String, spoken: String)? {
            guard let change = weekHours?.change, let text = figures.text(NativeFigure(.hours(change), as: .change))
            else { return nil }
            return (change, text.shown, text.spoken)
        }

        var topSpendingTime: (shown: String, spoken: String)? {
            guard kind == .topSpending, let top = snapshot.week.categories.first, top.complete, !top.isOther,
                let flow = figures.basis?.expense(snapshot.week.life)
            else { return nil }
            return figures.text(NativeFigure(.hours(flow.categories[top.categoryID]), as: .cost))
        }

        private var emptySentence: LocalizedStringKey? {
            switch kind {
            case .week where snapshot.week.days.allSatisfy(\.eventIDs.isEmpty): "No records this week"
            case .topSpending where snapshot.week.categories.isEmpty: "No spending yet"
            default: nil
            }
        }

        var hue: Color {
            switch kind {
            case .topSpending: snapshot.week.categories.first.map(OverviewColors.category) ?? Lumen.tint(palette)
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
                if dynamicTypeSize.isAccessibilitySize {
                    text.font(.headline)
                    goalCaption
                } else {
                    HStack(alignment: .lastTextBaseline, spacing: 8) {
                        goalCaption
                        Spacer(minLength: 0)
                        text.font(.subheadline.weight(.semibold)).monospacedDigit()
                            .contentTransition(
                                reduceMotion
                                    ? .identity
                                    : .numericText(value: percent.map(NativeChartValue.fraction(percent:)) ?? 0))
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
            case .topSpending: snapshot.week.categories.first?.isEstimated == true
            case .netWorth, .assets, .liabilities: snapshot.capital.isEstimated
            case .goals: goal?.isEstimated == true
            default: false
            }
        }

        private var goalReached: Bool {
            guard let needed = completeGoal?.value?.needed else { return false }
            return needed.value == .zero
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
                let value = (change.isEstimated ? "≈\u{00A0}" : "") + text.money(magnitude)
                let sentence =
                    change.amount.isZero && !change.isEstimated
                    ? text("Unchanged since \(since)")
                    : change.amount.isNegative
                        ? text("Down \(value) since \(since)") : text("Up \(value) since \(since)")
                let percent = change.compactPercent.map {
                    " · " + OverviewPresentation.percentage($0, locale: locale, compact: true)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    LumenTileChangeGlyph(
                        change: .init(
                            negative: change.amount.isNegative, zero: change.amount.isZero, upIsGood: false))
                    Text(verbatim: sentence + (change.amount.isZero ? "" : percent ?? ""))
                        .foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("native.overview.tile.liabilities.change")
                }
                .font(.caption)
            }
        }

        func targetReadout(_ money: Money) -> some View {
            let value = hidden ? "••••" : Localizer(locale: locale).money(money)
            let sentence = Text.shell("of \(value)")
            let spoken =
                hidden
                ? Localizer(locale: locale)("Amounts are hidden")
                : Localizer(locale: locale)(
                    "of \(OverviewPresentation.spoken(money, estimated: false, locale: locale))")
            return sentence.fixedSize(horizontal: false, vertical: true)
                .font(.body).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                .accessibilityLabel(Text(verbatim: spoken))
        }
    }
#endif
