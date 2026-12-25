#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionCalendarSection: View {
        let data: NativeSubscriptionCostsData
        let shown: NativeSubscriptionPlan
        let focus: NativeSubscriptionPlanRow?
        let isFocusSelected: Bool
        let month: String?
        let excluded: Set<EntityID<Subscription>>
        let select: (String) -> Void
        @Environment(\.locale) private var locale

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }

        private func title(whatIf: Bool) -> Text {
            Text(
                verbatim: ([text.localized("Renewal calendar")] + (focus.map { [$0.name] } ?? [])
                    + (whatIf ? [text.localized("What if")] : []))
                    .joined(separator: " · "))
        }

        private func calendar() throws -> NativeSubscriptionCalendar? {
            guard let focus else { return try NativeSubscriptionCalendar.make(plan: shown) }
            let others = Set(shown.rows.map(\.id)).subtracting([focus.id])
            return try NativeSubscriptionCalendar.make(plan: shown.without(others))
        }

        var body: some View {
            Section {
                switch Result(catching: { try calendar() }) {
                case .success(let calendar?):
                    NativeRenewalCalendar(
                        calendar: calendar, clusters: data.clusters, selected: month, focus: focus,
                        isFocusSelected: isFocusSelected, excluded: excluded, today: data.today, select: select)
                case .success(nil), .failure:
                    Text.shell("Unavailable").font(Font.allo(.subheadline))
                        .foregroundStyle(OverviewColors.secondaryLabel)
                }
            } header: {
                title(whatIf: true).hidden().overlay(alignment: .bottomLeading) {
                    title(whatIf: !excluded.isEmpty)
                }
                .foregroundStyle(OverviewColors.secondaryLabel)
            }
        }
    }

    struct NativeSubscriptionSelectionSection: View {
        let month: NativeSubscriptionPlanMonth?
        let row: NativeSubscriptionPlanRow?
        let excluded: Set<EntityID<Subscription>>
        let scope: NativeSubscriptionCostsScope
        let today: FinancialDate
        let clear: () -> Void
        @Environment(\.locale) private var locale

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }

        var body: some View {
            Section {
                Button(action: clear) { Text.shell("Clear selection") }
                    .buttonStyle(.actionCapsule)
                if let month, !month.charges.isEmpty {
                    NativeSubscriptionMonthCharges(month: month, excluded: excluded, scope: scope, today: today)
                }
                if let row {
                    NavigationLink(value: scope.route(to: row.subscriptionID)) {
                        Text(verbatim: text.localized("Open \(row.name)"))
                    }
                    .accessibilityIdentifier("native.chart.subscriptionPlan.open")
                }
            } header: {
                if let month, !month.charges.isEmpty {
                    Text(verbatim: text.localized("Charges in \(text.monthName(month.start))"))
                        .foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }
#endif
