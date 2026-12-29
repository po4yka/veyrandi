#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionCostsScope: Hashable, Sendable {
        let root: RootDestination
        let spaceID: UUID

        func route(to ownerID: EntityID<Subscription>) -> ShellRoute {
            .subscription(root: root, spaceID: spaceID, ownerID: ownerID.rawValue)
        }
    }

    struct NativeSubscriptionPlanRows: View {
        let plan: NativeSubscriptionPlan
        let period: NativeSubscriptionRowPeriod
        let scope: NativeSubscriptionCostsScope
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?

        var body: some View {
            let numbers = NativePlanNumbers(hidden ? ledger?.book?.planning : nil)
            let sequence = numbers.subscriptions
            let rows =
                hidden
                ? plan.rows.sorted { sequence[$0.subscriptionID, default: 0] < sequence[$1.subscriptionID, default: 0] }
                : plan.rows
            ForEach(rows) { row in
                NavigationLink(value: scope.route(to: row.subscriptionID)) {
                    NativeSubscriptionMarkedRow(id: row.subscriptionID) {
                        NativeSubscriptionPlanRowView(
                            row: row,
                            name: hidden ? numbers.subscription(row.subscriptionID, locale: locale) : row.name,
                            complete: plan.isComplete, period: period, today: today)
                    }
                }
                .accessibilityIdentifier("native.chart.subscriptionPlan.row.\(row.subscriptionID.rawValue.uuidString)")
            }
        }
    }

    struct NativeSubscriptionMarkedRow<Content: View>: View {
        let id: EntityID<Subscription>
        @ViewBuilder let content: Content
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            HStack(spacing: 12) {
                if !textSize.isAccessibilitySize {
                    NativeEntityMark(identity: .subscription(id, in: ledger?.book))
                }
                content
            }
        }
    }

    struct NativeSubscriptionCostAmount: View {
        let money: Money?
        let today: FinancialDate?
        var prominent = false
        var estimated = false
        @Figures private var figures

        var body: some View {
            OverviewAmount(
                money: money, prominent: prominent, estimated: estimated,
                time: money.flatMap { figures.text($0, on: today, as: .cost, estimated: estimated) })
        }
    }

    func nativePlanRowLayout(_ textSize: DynamicTypeSize) -> AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    private struct NativeSubscriptionPlanRowView: View {
        let row: NativeSubscriptionPlanRow
        let name: String
        let complete: Bool
        let period: NativeSubscriptionRowPeriod
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }

        private var subtitle: String {
            var parts = [period == .month ? text.localized("Average a month") : text.charges(row.chargeCount)]
            if let end = row.endsOn {
                parts.append(
                    row.cancelled
                        ? text.localized("Ends on \(text.fullDay(end))")
                        : text.localized("Planned until \(text.fullDay(end))"))
            }
            return parts.joined(separator: " · ")
        }

        var body: some View {
            let layout = nativePlanRowLayout(textSize)
            VStack(alignment: .leading, spacing: 8) {
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: name)
                        Text(verbatim: subtitle).font(Font.allo(.footnote)).foregroundStyle(
                            OverviewColors.secondaryLabel)
                    }
                    if !textSize.isAccessibilitySize { Spacer(minLength: 12) }
                    figures
                }
                NativeShareTrack(fraction: complete ? shareFraction : nil)
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private var figures: some View {
            if !hidden {
                VStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                    if row.hasGap {
                        Text.shell("Incomplete")
                    } else {
                        amount
                    }
                    if complete, let share = text.share(row) {
                        Text(verbatim: share).font(Font.allo(.footnote)).monospacedDigit()
                            .foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
            }
        }

        @ViewBuilder private var amount: some View {
            switch period {
            case .year:
                NativeSubscriptionCostAmount(money: row.total, today: today)
            case .month:
                let average = row.averageMonth
                NativeSubscriptionCostAmount(
                    money: OverviewPresentation.money(average), today: today,
                    estimated: OverviewPresentation.wasRounded(average))
            }
        }

        private var shareFraction: Double? {
            row.share.flatMap { OverviewChartGeometry.value(ExactQuantity(value: $0, unit: .scalar)) }
        }
    }

    struct NativeSubscriptionOtherCurrencyRows: View {
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        let rows: [NativeSubscriptionOtherCurrencyRow]
        let scope: NativeSubscriptionCostsScope
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let layout = nativePlanRowLayout(textSize)
            let numbers = NativePlanNumbers(hidden ? ledger?.book?.planning : nil)
            ForEach(rows) { row in
                NavigationLink(value: scope.route(to: row.subscriptionID)) {
                    NativeSubscriptionMarkedRow(id: row.subscriptionID) {
                        layout {
                            VStack(alignment: .leading, spacing: 2) {
                                if hidden {
                                    Text(verbatim: numbers.subscription(row.subscriptionID, locale: locale))
                                } else {
                                    Text(verbatim: row.name)
                                }
                                Text(verbatim: NativeSubscriptionPlanText(locale: locale).charges(row.chargeCount))
                                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                            }
                            if !textSize.isAccessibilitySize { Spacer(minLength: 12) }
                            if !hidden { NativeSubscriptionCostAmount(money: row.total, today: today) }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier(
                    "native.chart.subscriptionPlan.other.\(row.subscriptionID.rawValue.uuidString)")
            }
        }
    }

    struct NativeSubscriptionMonthCharges: View {
        let month: NativeSubscriptionPlanMonth
        let excluded: Set<EntityID<Subscription>>
        let scope: NativeSubscriptionCostsScope
        let today: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let layout = nativePlanRowLayout(textSize)
            ForEach(month.charges) { charge in
                let isOff = excluded.contains(charge.subscriptionID)
                NavigationLink(value: scope.route(to: charge.subscriptionID)) {
                    NativeSubscriptionMarkedRow(id: charge.subscriptionID) {
                        layout {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: charge.name)
                                Text(verbatim: NativeSubscriptionPlanText(locale: locale).day(charge.date))
                                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                            }
                            if !textSize.isAccessibilitySize { Spacer(minLength: 12) }
                            NativeSubscriptionCostAmount(money: charge.amount, today: today).strikethrough(isOff)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(isOff ? Text.shell("What if") : Text(verbatim: ""))
                }
            }
        }
    }
#endif
