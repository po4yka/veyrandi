#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionCostViews: View {
        let data: NativeSubscriptionCostsData
        let selectedMonth: String?
        let selectMonth: (String) -> Void
        @Binding var excluded: Set<EntityID<Subscription>>
        @Environment(\.amountsHidden) private var hidden

        private var plan: NativeSubscriptionPlan { data.plan }

        var body: some View {
            if plan.isComplete, plan.hasPlottedCharges {
                if hidden {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Renewal calendar")
                        Text.shell("Charge stream")
                        Text.shell("Share of the month")
                        Text.shell("What if")
                    }
                    .font(Font.allo(.subheadline))
                    .foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityElement(children: .contain)
                    .lumenOpenRows()
                } else {
                    shownSections
                }
            }
        }

        @ViewBuilder private var shownSections: some View {
            if let calendar = data.calendar {
                Section {
                    NativeRenewalCalendar(
                        calendar: calendar, selected: selectedMonth, today: data.today, select: selectMonth)
                } header: {
                    Text.shell("Renewal calendar").foregroundStyle(OverviewColors.secondaryLabel)
                } footer: {
                    Text.shell(
                        """
                        A dot is a charge; a large dot is a charge of at least 60 percent of the largest. \
                        A bold month is more than 15 percent above the average month.
                        """)
                }
            }
            if let stream = data.stream {
                Section {
                    NativeChargeStream(stream: stream, today: data.today)
                } header: {
                    Text.shell("Charge stream").foregroundStyle(OverviewColors.secondaryLabel)
                } footer: {
                    Text.shell(
                        """
                        A bar runs from the first to the last planned charge; a dot is a charge; \
                        an arrow is a price change, with the new price.
                        """)
                }
            }
            if let share = data.share {
                Section {
                    NativeSubscriptionMonthShareRows(share: share, today: data.today)
                } header: {
                    Text.shell("Share of the month").accessibilityIdentifier("native.chart.subscriptionShare")
                        .foregroundStyle(OverviewColors.secondaryLabel)
                } footer: {
                    Text.shell(
                        """
                        The planned average month of subscriptions against the totals recorded this month \
                        so far.
                        """)
                }
            }
            whatIf
        }

        @ViewBuilder private var whatIf: some View {
            switch Result(catching: { try NativeSubscriptionWhatIf.make(plan: plan, excluding: excluded) }) {
            case .success(let result?):
                Section {
                    NativeSubscriptionWhatIfResult(result: result, today: data.today)
                } header: {
                    Text.shell("What if").foregroundStyle(OverviewColors.secondaryLabel)
                }
                Section {
                    NativeSubscriptionWhatIfToggles(rows: plan.rows, today: data.today, excluded: $excluded)
                } header: {
                    Text.shell("Turn a subscription off to see the plan without it.").textCase(nil).foregroundStyle(
                        OverviewColors.secondaryLabel)
                } footer: {
                    Text.shell("A what-if only. Nothing is paused or cancelled, and the plan stays the same.")
                }
            case .success(nil):
                EmptyView()
            case .failure:
                Section {
                    Text.shell("Unavailable").font(Font.allo(.subheadline)).foregroundStyle(
                        OverviewColors.secondaryLabel)
                } header: {
                    Text.shell("What if").foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }

    enum NativeSubscriptionRowPeriod: String, CaseIterable, Hashable {
        case year, month
    }

    struct NativeSubscriptionRowPeriodControl: View {
        @Binding var period: NativeSubscriptionRowPeriod
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    choice(.year, key: "In 12 months")
                    choice(.month, key: "A month")
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text.shell("Amounts shown for"))
                .accessibilityIdentifier("native.chart.subscriptionRows.period")
            } else {
                Picker(selection: $period) {
                    Text.shell("In 12 months").tag(NativeSubscriptionRowPeriod.year)
                    Text.shell("A month").tag(NativeSubscriptionRowPeriod.month)
                } label: {
                    Text.shell("Amounts shown for")
                }
                .pickerStyle(.segmented).accessibilityIdentifier("native.chart.subscriptionRows.period")
            }
        }

        private func choice(_ choice: NativeSubscriptionRowPeriod, key: LocalizedStringKey) -> some View {
            Button {
                period = choice
            } label: {
                HStack {
                    Text.shell(key)
                    Spacer()
                    if period == choice { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(period == choice ? .isSelected : [])
            .accessibilityIdentifier("native.chart.subscriptionRows.period.\(choice.rawValue)")
        }
    }
#endif
