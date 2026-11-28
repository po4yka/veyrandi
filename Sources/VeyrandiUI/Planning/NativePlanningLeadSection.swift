#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanningLeadBlock: View {
        let lead: NativePlanningLead
        let plan: BudgetPlan?
        let shares: NativeBudgetBarShares?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var scope = false

        var body: some View {
            NativeBudgetLeadCard(
                lead: lead, name: NativeBudgetLeadName.text(plan, hidden: hidden, locale: locale), shares: shares
            ) {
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
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.borderless)
                    .padding(.vertical, -10)
                    .accessibilityIdentifier("native.planning.lead.scope")
                }
            } extra: {
                EmptyView()
            }
            .sheet(isPresented: $scope) { if let plan { NativeBudgetScopeSheet(plan: plan) } }
        }
    }

    enum NativeBudgetLeadName {
        static func text(_ plan: BudgetPlan?, hidden: Bool, locale: Locale) -> String {
            guard let plan else { return Localizer(locale: locale)("Budget") }
            return NativePlanningOwnerLabel.text(
                plan.budget.definition.name, kind: .budget, hidden: hidden, locale: locale)
        }
    }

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
            LumenList {
                Section {
                    LabeledContent {
                        Text(verbatim: plan.budget.definition.currency.code).foregroundStyle(Lumen.secondaryInk)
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
                                .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Period")
                        }
                    }
                    LabeledContent {
                        Text(verbatim: envelopes.formatted(.number.locale(locale))).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Envelopes")
                    }
                }
                .accessibilityElement(children: .contain)
                Section {
                    Button {
                        do {
                            editor = .init(input: try NativeBudgetInput(editing: plan))
                        } catch {
                            NativeFailureLog.record("planning lead budget edit input", error)
                        }
                    } label: {
                        Text.shell("Edit budget")
                    }
                    .accessibilityIdentifier("native.planning.scope.edit").nativeWriteControl()
                }
            }
        }

        private var envelopes: Int { plan.rules.filter { $0.metadata.state.isActive }.count }
    }

    struct NativePlanningNoBudget: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell("No budget yet").font(.headline).accessibilityIdentifier("shell.empty.planning")
                Text.shell("A budget shows what is left to spend in each period.").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
#endif
