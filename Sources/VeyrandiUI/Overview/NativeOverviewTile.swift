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
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var pressed = false
        private var goal: NativeOverviewGoal? {
            snapshot.firstGoal
        }

        private var completeGoal: GoalProgress.Result? {
            guard let result = goal?.progress, result.coverage == .complete else { return nil }
            return result
        }

        /// The bento order: header, scope, figure, then the chart and its caption at the foot of the card, so that
        /// the charts of one row share a baseline when the row makes the tiles equal in height.
        var body: some View {
            ZStack(alignment: .topLeading) {
                // A touch anywhere on the card opens the detail and presses the card. Assistive technology keeps the
                // one title button (DESIGN.md section 4), so this link is hidden from it.
                NavigationLink(value: route) {
                    // The touch shape reaches over the card padding too.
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
            .lumenTileMotion(pressed: pressed)
        }

        @ViewBuilder private var content: some View {
            VStack(alignment: .leading, spacing: 10) {
                scopeCaption
                if let emptySentence {
                    Text.shell(emptySentence).font(.body).foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    LumenMoneyText(
                        money: amount, currency: snapshot.query.reportingCurrency, size: .card,
                        signed: kind == .netWorth, estimated: estimated
                    )
                    .frostOnShow(hidden: hidden)
                    // A new month rolls the digits of the figure.
                    .animation(reduceMotion ? nil : Motion.settle(), value: amount)
                }
                if kind == .goals, let goalTarget {
                    targetReadout(goalTarget)
                }
                // The change in words sits under the amount owed, above its line.
                if kind == .liabilities, !hidden, let change = snapshot.capital.liabilityChange {
                    liabilityChange(change)
                }
                Spacer(minLength: 0)
                chartRow
                if !hidden, emptySentence == nil, !goalBeside {
                    caption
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
            return (try? .init(start: period.start, end: min(period.end, snapshot.query.today))) ?? period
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

        @ViewBuilder private var caption: some View {
            switch kind {
            case .week:
                delta(
                    "vs. same days last week", money: OverviewPresentation.money(snapshot.week.change),
                    estimated: snapshot.week.isEstimated)
            case .topSpending:
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(snapshot.week.categories.prefix(4).enumerated()), id: \.offset) { _, category in
                        LumenTileLegendRow(
                            color: OverviewColors.category(category),
                            name: category.name
                                ?? Localizer(locale: locale)(category.isOther ? "Other" : "Uncategorized"),
                            percent: OverviewPresentation.percentage(
                                category.compactPercent, locale: locale, compact: true))
                    }
                }
            case .netWorth:
                VStack(alignment: .leading, spacing: 8) {
                    delta("Cash flow", money: snapshot.capital.cashFlow, estimated: snapshot.capital.isEstimated)
                    delta(
                        "Valuation change", money: snapshot.capital.valuationChange,
                        estimated: snapshot.capital.isEstimated)
                }
            case .assets where snapshot.capital.assets.contains { $0.compactPercent == nil }:
                Text.shell("Shares are not shown: a value is unavailable.")
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            case .assets:
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(snapshot.capital.assets.prefix(3).enumerated()), id: \.element.id) { index, asset in
                        LumenTileLegendRow(
                            color: NativeOverviewTileChart.assetColor(index, palette: palette), name: asset.name,
                            percent: OverviewPresentation.percentage(
                                asset.compactPercent, locale: locale, compact: true))
                    }
                }
            case .liabilities:
                VStack(alignment: .leading, spacing: 4) {
                    if let next = nextDebtPayment, let date = NativeFinancialDay.display(next.date) {
                        let amount = Localizer(locale: locale).money(next.amount)
                        let day = date.formatted(.dateTime.locale(locale).day().month())
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Image(systemName: "calendar").foregroundStyle(Lumen.tint(palette))
                                .accessibilityHidden(true)
                            Text.shell("Next payment \(amount) on \(day)")
                                .foregroundStyle(OverviewColors.secondaryLabel)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("native.overview.tile.liabilities.next")
                        }
                        .font(.caption)
                    }
                }
            case .goals where goalReached:
                Label {
                    Text.shell("Reached")
                } icon: {
                    Image(systemName: "checkmark")
                }
                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
            case .goals:
                delta(
                    "To go", money: OverviewPresentation.money(completeGoal?.value?.needed),
                    estimated: goal?.isEstimated == true, signed: false)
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
        /// A period tile with no records says so in place of a zero figure.
        private var emptySentence: LocalizedStringKey? {
            switch kind {
            case .week where snapshot.week.days.allSatisfy(\.eventIDs.isEmpty): "No records this week"
            case .topSpending where snapshot.week.categories.isEmpty: "No spending yet"
            default: nil
            }
        }

        private var colors: OverviewColors {
            .init(palette: palette)
        }

        /// The color of the subject of the tile: the wash of its slab and its badge. It adds no meaning that the
        /// title and the figure do not give.
        private var hue: Color {
            switch kind {
            case .topSpending: snapshot.week.categories.first.map(OverviewColors.category) ?? Lumen.tint(palette)
            case .netWorth: Lumen.income
            case .liabilities: Lumen.warning
            default: Lumen.tint(palette)
            }
        }

        /// The tile chart, and for the goal its caption beside the ring.
        @ViewBuilder var chartRow: some View {
            if goalBeside {
                // The small ring with what is left beside it, or under it.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        NativeOverviewTileChart(kind: kind, snapshot: snapshot).frame(width: 72)
                        if !hidden { caption.fixedSize() }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        NativeOverviewTileChart(kind: kind, snapshot: snapshot).frame(width: 72)
                        if !hidden { caption }
                    }
                }
            } else if !(kind == .topSpending && dynamicTypeSize.isAccessibilitySize) {
                // At an accessibility text size the Top spending share list carries the ring's shares.
                NativeOverviewTileChart(kind: kind, snapshot: snapshot)
            }
            if kind == .goals, !hidden, dynamicTypeSize.isAccessibilitySize {
                Text(
                    verbatim: OverviewPresentation.percentage(
                        snapshot.firstGoal?.compactPercent, locale: locale, compact: true)
                ).font(.headline)
            }
        }

        private var title: String {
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

        /// The goal ring and its caption share a row, except at accessibility sizes, where the ring is wider.
        private var goalBeside: Bool {
            kind == .goals && !dynamicTypeSize.isAccessibilitySize
        }

        private var goalReached: Bool {
            guard let needed = completeGoal?.value?.needed else { return false }
            return needed.value == .zero
        }

        private var nextDebtPayment: NativeDebtPaymentStep? {
            guard let read = ledger.financialRead, let plans = ledger.book?.capital.debts else { return nil }
            return try? NativeDebtPaymentTimeline.next(of: plans, read: read, cutoff: snapshot.query.today)
        }
    }

    private extension NativeOverviewTile {
        func delta(
            _ label: LocalizedStringKey, money: Money?, estimated: Bool = false, signed: Bool = true
        ) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text.shell(label).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
                OverviewAmount(money: money, signed: signed, estimated: estimated)
            }
        }

        /// "Down EUR 600.00 since 31 Mar · -24%". A change from zero has no percent.
        @ViewBuilder func liabilityChange(_ change: NativeOverviewLiabilityChange) -> some View {
            if let date = NativeFinancialDay.display(change.basisDate) {
                let text = Localizer(locale: locale)
                let since = date.formatted(.dateTime.locale(locale).day().month().year())
                let magnitude =
                    (try? change.amount.isNegative ? change.amount.negated() : change.amount) ?? change.amount
                let value = (change.isEstimated ? "≈\u{00A0}" : "") + text.money(magnitude)
                let sentence =
                    change.amount.isZero && !change.isEstimated
                    ? text("Unchanged since \(since)")
                    : change.amount.isNegative
                        ? text("Down \(value) since \(since)") : text("Up \(value) since \(since)")
                let percent = change.compactPercent.map {
                    " · " + OverviewPresentation.percentage($0, locale: locale, compact: true)
                }
                Text(verbatim: sentence + (change.amount.isZero ? "" : percent ?? ""))
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.overview.tile.liabilities.change")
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
            // The sentence wraps at a large text size, so the target never truncates.
            return sentence.fixedSize(horizontal: false, vertical: true)
                .font(.body).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                .accessibilityLabel(Text(verbatim: spoken))
        }
    }

    private extension NativeOverviewTile {
        @ViewBuilder var heading: some View {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        LumenBadge(symbol: kind.overviewSymbol, hue: hue)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.secondary)
                    }
                    Text(verbatim: title).font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                HStack(spacing: 8) {
                    LumenBadge(symbol: kind.overviewSymbol, hue: hue)
                    Text(verbatim: title).font(.subheadline.weight(.semibold))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.secondary)
                }
            }
        }

    }

    struct NativeOverviewEmptyOwner: View {
        let kind: DashboardBlockKind
        @Environment(ShellState.self) private var shell
        var body: some View {
            List {
                Text.shell("Add source data to see this block.")
                Button {
                    shell.selection = destination
                } label: {
                    Text.shell("Open section")
                }.buttonStyle(.actionCapsule)
            }
            .navigationTitle(Text.shell(LocalizedStringKey(kind.overviewKey)))
        }

        private var destination: RootDestination {
            [.capital, .assets, .liabilities, .debt, .netWorth].contains(kind) ? .capital : .planning
        }
    }
#endif
