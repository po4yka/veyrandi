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
        @ScaledMetric(relativeTo: .body) private var bodyLineHeight: CGFloat = 24
        private var goal: NativeOverviewGoal? {
            snapshot.firstGoal
        }

        private var completeGoal: GoalProgress.Result? {
            guard let result = goal?.progress, result.coverage == .complete else { return nil }
            return result
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                NavigationLink(value: route) {
                    heading
                        .foregroundStyle(.primary).frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityIdentifier("native.overview.tile." + kind.overviewID)
                scopeCaption
                if let emptySentence {
                    Text.shell(emptySentence).font(.body).foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    OverviewAmount(money: amount, prominent: true, signed: kind == .netWorth, estimated: estimated)
                        .frostOnShow(hidden: hidden)
                }
                if kind == .goals, let goalTarget {
                    targetReadout(goalTarget)
                }
                // The change in words sits under the amount owed, above its line (mockup `ovDebtTile`).
                if kind == .liabilities, !hidden, let change = snapshot.capital.liabilityChange {
                    liabilityChange(change)
                }
                chartRow
                if !hidden, emptySentence == nil, !goalBeside {
                    caption
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 26))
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
                ForEach(Array(snapshot.week.categories.prefix(4).enumerated()), id: \.offset) { _, category in
                    HStack(alignment: .firstTextBaseline) {
                        Circle().fill(OverviewColors.category(category)).frame(width: 7, height: 7).accessibilityHidden(
                            true
                        )
                        Text(
                            verbatim: category.name
                                ?? Localizer(locale: locale)(category.isOther ? "Other" : "Uncategorized")
                        )
                        Spacer(minLength: 0)
                        Text(
                            verbatim: OverviewPresentation.percentage(
                                category.compactPercent, locale: locale, compact: true
                            )
                        )
                        .foregroundStyle(OverviewColors.secondaryLabel)
                    }
                    .font(.caption)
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
                ForEach(Array(snapshot.capital.assets.prefix(3).enumerated()), id: \.element.id) { index, asset in
                    HStack(alignment: .firstTextBaseline) {
                        Circle().fill(colors.ink.opacity(NativeOverviewTileChart.assetShade(index)))
                            .frame(width: 7, height: 7).accessibilityHidden(true)
                        Text(verbatim: asset.name)
                        Spacer(minLength: 0)
                        Text(
                            verbatim: OverviewPresentation.percentage(
                                asset.compactPercent, locale: locale, compact: true
                            )
                        )
                    }
                    .font(.caption)
                }
            case .liabilities:
                VStack(alignment: .leading, spacing: 4) {
                    if let next = nextDebtPayment, let date = NativeFinancialDay.display(next.date) {
                        let amount = Localizer(locale: locale).money(next.amount)
                        let day = date.formatted(.dateTime.locale(locale).day().month())
                        Text.shell("Next payment \(amount) on \(day)")
                            .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("native.overview.tile.liabilities.next")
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

        /// The tile chart, and for the goal its caption beside the ring.
        @ViewBuilder var chartRow: some View {
            if goalBeside {
                // The small ring with what is left beside it (mockup `ovGoalTile`), or under it.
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
            } else {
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
            return ViewThatFits(in: .horizontal) {
                sentence.fixedSize(horizontal: true, vertical: true)
                ScrollView(.horizontal) { sentence.fixedSize(horizontal: true, vertical: true) }
                    .scrollIndicators(.hidden).frame(height: bodyLineHeight)
            }
            .font(.body).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
            .accessibilityLabel(Text(verbatim: spoken))
        }
    }

    private extension NativeOverviewTile {
        @ViewBuilder var heading: some View {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: kind.overviewSymbol)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.secondary)
                    }
                    Text(verbatim: title).font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: kind.overviewSymbol)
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
