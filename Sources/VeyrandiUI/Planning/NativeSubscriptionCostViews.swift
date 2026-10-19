#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The cost views of the Subscription costs page between the plan and the rows (DESIGN.md section 5, owner
    /// decisions of 2026-10-11 and 2026-10-14): the renewal calendar, the charge stream, the share of the month, and
    /// the what-if. They read the 12-month plan; a plan with a charge date that has no price shows none of them,
    /// because a gap is not a zero. Hidden amounts hide every view and keep the names of the sections. The what-if
    /// state belongs to the page, resets when the page closes, and writes nothing.
    struct NativeSubscriptionCostViews: View {
        let data: NativeSubscriptionCostsData
        let selectedMonth: String?
        let selectMonth: (String) -> Void
        @Binding var excluded: Set<EntityID<Subscription>>
        @Environment(\.amountsHidden) private var hidden

        private var plan: NativeSubscriptionPlan { data.plan }

        var body: some View {
            if plan.isComplete, plan.hasPlottedCharges {
                if hidden { hiddenSections } else { shownSections }
            }
        }

        @ViewBuilder private var shownSections: some View {
            if let calendar = data.calendar {
                Section {
                    NativeRenewalCalendar(calendar: calendar, selected: selectedMonth, select: selectMonth)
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
                    NativeChargeStream(stream: stream)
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
                    NativeSubscriptionMonthShareRows(share: share)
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

        /// The what-if is a cheap function of the plan and the switched-off subscriptions, so it follows the
        /// switches. A calculation that fails says so in the section; it never removes the section without a word.
        @ViewBuilder private var whatIf: some View {
            switch Result(catching: { try NativeSubscriptionWhatIf.make(plan: plan, excluding: excluded) }) {
            case .success(let result?):
                Section {
                    NativeSubscriptionWhatIfResult(result: result)
                } header: {
                    Text.shell("What if").foregroundStyle(OverviewColors.secondaryLabel)
                }
                Section {
                    NativeSubscriptionWhatIfToggles(rows: plan.rows, excluded: $excluded)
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
                    Text.shell("Unavailable").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                } header: {
                    Text.shell("What if").foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }

        /// Hidden amounts keep the names of the views and say why nothing shows. The names do not depend on the
        /// amounts: a name that appeared only when the month has a base would reveal that base.
        @ViewBuilder private var hiddenSections: some View {
            hiddenSection("Renewal calendar")
            hiddenSection("Charge stream")
            hiddenSection("Share of the month")
            hiddenSection("What if")
        }

        private func hiddenSection(_ title: LocalizedStringKey) -> some View {
            Section {
                Text.shell("Amounts are hidden").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
            } header: {
                Text.shell(title).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }
    }

    /// What the amounts of the rows of By subscription show: the 12-month amount, or that amount divided by 12.
    enum NativeSubscriptionRowPeriod: String, CaseIterable, Hashable {
        case year, month
    }

    /// The In 12 months and A month control above the rows. At accessibility text sizes it stacks as two rows.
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
