#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Where the Subscription costs page pushes the subscriptions that it lists: the root of the stack that holds the
    /// page and the space of the ledger. The page builds it once from its route and the ledger, so the rows need no
    /// ledger of their own.
    struct NativeSubscriptionCostsScope: Hashable, Sendable {
        let root: RootDestination
        let spaceID: UUID

        /// The route of the page of one subscription, in the stack that holds the costs page.
        func route(to ownerID: EntityID<Subscription>) -> ShellRoute {
            .subscription(root: root, spaceID: spaceID, ownerID: ownerID.rawValue)
        }
    }

    /// The rows of the plan, one for each subscription, largest first: the list equivalent of the radial plot
    /// (DESIGN.md section 5, subscription plan). Each row carries the 12-month amount, the charge count, and the
    /// whole-percent share as text and as a track. Hidden amounts keep the names, the counts, and the empty tracks.
    /// The amount of a row is its 12-month amount, or that amount divided by 12 as Average a month.
    struct NativeSubscriptionPlanRows: View {
        let plan: NativeSubscriptionPlan
        let period: NativeSubscriptionRowPeriod
        let scope: NativeSubscriptionCostsScope
        @Environment(\.amountsHidden) private var hidden

        /// Hidden mode orders by name, so the order does not describe the amounts.
        private var rows: [NativeSubscriptionPlanRow] {
            hidden
                ? plan.rows.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } : plan.rows
        }

        var body: some View {
            ForEach(rows) { row in
                NavigationLink(value: scope.route(to: row.subscriptionID)) {
                    NativeSubscriptionPlanRowView(row: row, complete: plan.isComplete, period: period)
                }
                .accessibilityIdentifier("native.chart.subscriptionPlan.row.\(row.subscriptionID.rawValue.uuidString)")
            }
        }
    }

    /// The layout of a name beside its figures; at accessibility text sizes the figures stack under the name.
    private func nativePlanRowLayout(_ textSize: DynamicTypeSize) -> AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    /// One row of the plan. The share track fills only when the whole plan is complete; an incomplete plan has no
    /// reliable share, so every track is the dashed empty track, and a hidden amount keeps the plain track.
    private struct NativeSubscriptionPlanRowView: View {
        let row: NativeSubscriptionPlanRow
        let complete: Bool
        let period: NativeSubscriptionRowPeriod
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }

        private var subtitle: String {
            var parts = [period == .month ? text.localized("Average a month") : text.charges(row.chargeCount)]
            if let end = row.endsOn { parts.append(text.localized("Ends on \(text.fullDay(end))")) }
            return parts.joined(separator: " · ")
        }

        var body: some View {
            let layout = nativePlanRowLayout(textSize)
            VStack(alignment: .leading, spacing: 8) {
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        if hidden { Text.shell("Subscription") } else { Text(verbatim: row.name) }
                        Text(verbatim: subtitle).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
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
                        Text(verbatim: share).font(.caption).monospacedDigit()
                            .foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
            }
        }

        /// The 12-month amount, or a twelfth of it quantized to the currency scale, half even, with the approximate
        /// sign when the quantization rounded it.
        @ViewBuilder private var amount: some View {
            switch period {
            case .year:
                OverviewAmount(money: row.total)
            case .month:
                let average = row.averageMonth
                OverviewAmount(
                    money: OverviewPresentation.money(average), estimated: OverviewPresentation.wasRounded(average))
            }
        }

        private var shareFraction: Double? {
            row.share.flatMap { OverviewChartGeometry.value(ExactQuantity(value: $0, unit: .scalar)) }
        }
    }

    /// The subscriptions whose price terms are in another currency: the original 12-month amount, outside the
    /// plot and the total (no conversion is invented).
    struct NativeSubscriptionOtherCurrencyRows: View {
        let rows: [NativeSubscriptionOtherCurrencyRow]
        let scope: NativeSubscriptionCostsScope
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let layout = nativePlanRowLayout(textSize)
            ForEach(rows) { row in
                NavigationLink(value: scope.route(to: row.subscriptionID)) {
                    layout {
                        VStack(alignment: .leading, spacing: 2) {
                            if hidden { Text.shell("Subscription") } else { Text(verbatim: row.name) }
                            Text(verbatim: NativeSubscriptionPlanText(locale: locale).charges(row.chargeCount))
                                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                        if !textSize.isAccessibilitySize { Spacer(minLength: 12) }
                        if !hidden { OverviewAmount(money: row.total) }
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier(
                    "native.chart.subscriptionPlan.other.\(row.subscriptionID.rawValue.uuidString)")
            }
        }
    }

    /// The charges of the selected month: the detail of a selected spoke and a list equivalent of the month.
    struct NativeSubscriptionMonthCharges: View {
        let month: NativeSubscriptionPlanMonth
        let scope: NativeSubscriptionCostsScope
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let layout = nativePlanRowLayout(textSize)
            ForEach(month.charges) { charge in
                NavigationLink(value: scope.route(to: charge.subscriptionID)) {
                    layout {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: charge.name)
                            Text(verbatim: NativeSubscriptionPlanText(locale: locale).day(charge.date))
                                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                        if !textSize.isAccessibilitySize { Spacer(minLength: 12) }
                        OverviewAmount(money: charge.amount)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
#endif
