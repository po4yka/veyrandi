#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionCostViews: View {
        let data: NativeSubscriptionCostsData
        @Binding var excluded: Set<EntityID<Subscription>>
        @Environment(\.amountsHidden) private var hidden

        private var plan: NativeSubscriptionPlan { data.plan }

        var body: some View {
            if plan.isComplete, plan.hasPlottedCharges {
                if hidden {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Renewal calendar")
                        Text.shell("What if")
                        Text.shell("Charge stream")
                        Text.shell("Share of the month")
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
            whatIf
            if let stream = data.stream {
                Section {
                    NativeChargeStream(stream: stream, today: data.today)
                } header: {
                    Text.shell("Charge stream").foregroundStyle(OverviewColors.secondaryLabel)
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
        }

        @ViewBuilder private var whatIf: some View {
            switch Result(catching: { try NativeSubscriptionWhatIf.make(plan: plan, excluding: excluded) }) {
            case .success(let result?):
                Section {
                    NativeSubscriptionWhatIfResult(result: result, today: data.today)
                    NativeSubscriptionWhatIfToggles(rows: plan.rows, today: data.today, excluded: $excluded)
                    if result.isActive { NativeSubscriptionWhatIfSaving(result: result, today: data.today) }
                } header: {
                    Text.shell("What if").foregroundStyle(OverviewColors.secondaryLabel)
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
