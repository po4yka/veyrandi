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
                NavigationLink {
                    destination
                } label: {
                    heading
                        .foregroundStyle(.primary).frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityIdentifier("native.overview.tile." + kind.overviewID)
                scopeCaption
                OverviewAmount(money: amount, prominent: true, signed: kind == .netWorth, estimated: estimated)
                if kind == .goals, let goalTarget {
                    targetReadout(goalTarget)
                }
                NativeOverviewTileChart(kind: kind, snapshot: snapshot)
                if kind == .goals, !hidden, dynamicTypeSize.isAccessibilitySize {
                    Text(
                        verbatim: OverviewPresentation.percentage(
                            snapshot.firstGoal?.compactPercent, locale: locale, compact: true)
                    ).font(.headline)
                }
                if !hidden {
                    caption
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .topLeading)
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
            case .assets:
                ForEach(Array(snapshot.capital.assets.prefix(3).enumerated()), id: \.element.id) { _, asset in
                    HStack {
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
                if let change = snapshot.capital.liabilityChange {
                    let unchanged = change.amount.isZero && !change.isEstimated
                    if unchanged, let date = NativeFinancialDay.display(change.basisDate) {
                        Text.shell("Unchanged since \(date.formatted(.dateTime.locale(locale).day().month().year()))")
                            .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            OverviewAmount(money: change.amount, signed: true, estimated: change.isEstimated)
                            if let date = NativeFinancialDay.display(change.basisDate) {
                                Text.shell(
                                    "Change since \(date.formatted(.dateTime.locale(locale).day().month().year()))"
                                )
                                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                            }
                        }
                    }
                }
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

        @ViewBuilder private var destination: some View {
            switch kind {
            case .week: NativeOverviewDaysList(snapshot: snapshot, weekly: true)
            case .topSpending:
                ScrollView { NativeOverviewCategories(snapshot: snapshot, weekly: true, fullList: true).padding(20) }
                    .navigationTitle(Text.shell("Top spending"))
            case .netWorth: NativeOverviewCapitalHistory(snapshot: snapshot)
            case .liabilities: NativeOverviewPositions(snapshot: snapshot, liabilities: true)
            case .assets: NativeOverviewPositions(snapshot: snapshot, liabilities: false)
            case .goals:
                if let goal {
                    NativeGoalDetail(goalID: goal.goalID)
                } else {
                    NativeOverviewEmptyOwner(kind: .goals)
                }
            default: NativeOverviewEmptyOwner(kind: kind)
            }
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
                    Text(verbatim: title).font(.headline).fixedSize(horizontal: false, vertical: true)
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: kind.overviewSymbol)
                    Text(verbatim: title).font(.headline)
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
