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
        @Environment(\.dynamicTypeSize) private var textSize
        private var goal: NativeOverviewGoal? {
            snapshot.firstGoal
        }

        private var completeGoal: GoalProgress.Result? {
            guard let result = goal?.progress, result.coverage == .complete else { return nil }
            return result
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NavigationLink {
                    destination
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: kind.overviewSymbol)
                        Text(verbatim: title).font(.headline)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.secondary)
                    }
                    .foregroundStyle(.primary).frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityIdentifier("native.overview.tile." + kind.overviewID)
                scopeCaption
                OverviewAmount(money: amount, prominent: true, signed: kind == .netWorth, estimated: estimated)
                if kind == .goals, let goalTarget {
                    OverviewAmount(money: goalTarget).foregroundStyle(OverviewColors.secondaryLabel)
                }
                NativeOverviewTileChart(kind: kind, snapshot: snapshot)
                if !hidden {
                    caption
                }
            }
            .padding(16)
            .frame(
                maxWidth: .infinity, minHeight: textSize.isAccessibilitySize ? 0 : 265, maxHeight: .infinity,
                alignment: .topLeading
            )
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 26))
        }

        @ViewBuilder private var scopeCaption: some View {
            if [.liabilities, .assets].contains(kind), let date = NativeFinancialDay.display(snapshot.capital.asOf) {
                Text(date, format: .dateTime.day().month().year()).font(.subheadline).foregroundStyle(
                    OverviewColors.secondaryLabel)
            } else {
                Text.shell(LocalizedStringKey(scopeKey)).font(.subheadline).foregroundStyle(
                    OverviewColors.secondaryLabel)
            }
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

        private var scopeKey: String {
            switch kind {
            case .week: "Spent in the selected week"
            case .topSpending: "Top category in the selected week"
            case .netWorth: "Change in the selected month"
            case .liabilities, .assets: "As of today"
            case .goals: "Assigned to the first goal"
            default: "Overview"
            }
        }

        private var estimated: Bool {
            switch kind {
            case .week: snapshot.week.isEstimated
            case .topSpending: snapshot.week.categories.first?.isEstimated == true
            case .netWorth, .assets, .liabilities: snapshot.capital.isEstimated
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
                Text.shell("Change from the same days last week").font(.caption).foregroundStyle(
                    OverviewColors.secondaryLabel)
                OverviewAmount(
                    money: OverviewPresentation.money(snapshot.week.change), signed: true,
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
                Text.shell("Cash flow").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                OverviewAmount(
                    money: snapshot.capital.cashFlow, signed: true, estimated: snapshot.capital.isEstimated)
                Text.shell("Valuation change").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                OverviewAmount(
                    money: snapshot.capital.valuationChange, signed: true, estimated: snapshot.capital.isEstimated)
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
                    OverviewAmount(money: change.amount, signed: true, estimated: change.isEstimated)
                    if let date = NativeFinancialDay.display(change.basisDate) {
                        Text.shell("Change since \(date.formatted(.dateTime.locale(locale).day().month().year()))")
                            .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
            case .goals:
                Text.shell("To go").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                OverviewAmount(money: OverviewPresentation.money(completeGoal?.value?.needed))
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
