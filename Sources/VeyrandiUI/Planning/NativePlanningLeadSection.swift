#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The lead of Planning: the Remaining hero, the summary sentence, the share bar and the pace chart of the first expense-limit
    /// budget, with the scope sheet behind the info button. A space with no budget gets `No budget yet` and the
    /// capsule `Set a budget` instead (root handoff, Planning entry points).
    struct NativePlanningLeadBlock: View {
        let lead: NativePlanningLead
        let plan: BudgetPlan?
        let shares: NativeBudgetBarShares?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var scope = false

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text.shell(lead.remaining == nil ? "Over" : "Remaining").font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if plan != nil {
                        Button {
                            scope = true
                        } label: {
                            Label {
                                Text.shell("Budget scope")
                            } icon: {
                                Image(systemName: "info.circle")
                            }
                            .labelStyle(.iconOnly)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("native.planning.lead.scope")
                    }
                }
                if let figure = lead.remaining ?? lead.pace.overBy {
                    NativePlanAmount(value: figure.money).font(.largeTitle.weight(.semibold))
                        .accessibilityIdentifier("native.planning.lead.remaining")
                }
                NativePlanningLeadSentence(lead: lead)
                if let shares { NativeBudgetBar(shares: shares, style: .lead) }
                NativeBudgetPaceChart(pace: lead.pace)
            }
            .padding(.vertical, 4)
            .sheet(isPresented: $scope) { if let plan { NativeBudgetScopeSheet(plan: plan) } }
        }
    }

    /// What the budget counts: its name, currency, cycle, current period and envelopes, then `Edit budget`.
    struct NativeBudgetScopeSheet: View {
        let plan: BudgetPlan
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var editor: BudgetEditorRoute?

        var body: some View {
            NavigationStack {
                list
                    .navigationTitle(
                        Text(
                            verbatim: NativePlanningOwnerLabel.text(
                                plan.budget.definition.name, kind: .budget, hidden: hidden, locale: locale))
                    )
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                        }
                    }
                    .sheet(item: $editor) { route in NativeBudgetForm(input: route.input, locale: locale, draft: nil) }
            }
        }

        private var list: some View {
            List {
                Section {
                    LabeledContent {
                        Text(verbatim: plan.budget.definition.currency.code)
                    } label: {
                        Text.shell("Currency")
                    }
                    LabeledContent {
                        NativeBudgetCycleLabel(cycle: plan.schedule.cycle)
                    } label: {
                        Text.shell("Cycle")
                    }
                    if let today = NativeFinancialDay.current(referenceDate),
                        let period = NativeBudgetPace.currentPeriod(in: plan, today: today)
                    {
                        LabeledContent {
                            Text(verbatim: OverviewPresentation.period(period.definition.dates, locale: locale))
                        } label: {
                            Text.shell("Period")
                        }
                    }
                    LabeledContent {
                        Text(verbatim: envelopes.formatted(.number.locale(locale)))
                    } label: {
                        Text.shell("Envelopes")
                    }
                }
                .accessibilityElement(children: .contain)
                Section {
                    Button {
                        if let input = try? NativeBudgetInput(editing: plan) { editor = .init(input: input) }
                    } label: {
                        Text.shell("Edit budget")
                    }
                    .accessibilityIdentifier("native.planning.scope.edit").nativeWriteControl()
                }
            }
        }

        private var envelopes: Int { plan.rules.filter { $0.metadata.state.isActive }.count }
    }

    /// The lead of a space with no expense-limit budget.
    struct NativePlanningNoBudget: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell("No budget yet").font(.headline).accessibilityIdentifier("shell.empty.planning")
                Text.shell("A budget shows what is left to spend in each period.").foregroundStyle(.secondary)
            }
        }
    }
#endif
