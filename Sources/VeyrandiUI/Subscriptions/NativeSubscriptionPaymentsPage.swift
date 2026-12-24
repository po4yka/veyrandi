#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionPaymentsPage: View {
        let owner: EntityID<Subscription>
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var saving = false
        @State private var failed = false
        @State private var showsAll = false

        var body: some View {
            LumenList {
                if let book = ledger.book, let plan = plan(in: book) {
                    if failed { Text.shell("Could not save") }
                    linkedCharges(plan, in: book)
                    if plan.subscription.metadata.state.isActive {
                        availableCharges(plan, in: book)
                    }
                }
            }
            .navigationTitle(Text.shell("Payments")).toolbarTitleDisplayMode(.inline)
        }

        @ViewBuilder private func linkedCharges(_ plan: SubscriptionPlan, in book: LedgerBook) -> some View {
            if !plan.actualLinks.isEmpty {
                let accepted = Set(book.effectiveActualLinks(for: plan).map(\.id))
                Section {
                    ForEach(plan.actualLinks, id: \.id) { link in
                        if accepted.contains(link.id),
                            let event = book.events.first(where: {
                                $0.components.contains { $0.id == link.actual.id }
                            })
                        {
                            NativeTransactionRow(event: event)
                        } else {
                            Text.shell("Unavailable")
                        }
                        Button {
                            Task { await change(link.actual.id, linked: false) }
                        } label: {
                            Text.shell("Unlink")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(saving || hidden)
                        .nativeWriteControl()
                    }
                } header: {
                    Text.shell("Payments")
                }
            }
        }

        private func availableCharges(_ plan: SubscriptionPlan, in book: LedgerBook) -> some View {
            let choices =
                showsAll
                ? NativeSubscriptionStatus.chargeChoices(plan, book: book, through: today)
                : NativeSubscriptionStatus.suggestedCharges(plan, book: book, through: today)
            return Section {
                if choices.isEmpty { Text.shell("No record to link") }
                ForEach(choices, id: \.component.id) { choice in
                    VStack(alignment: .leading, spacing: 4) {
                        NativeTransactionRow(event: choice.event)
                        LabeledContent {
                            NativePlanAmount(value: choice.component.amount)
                        } label: {
                            Button {
                                Task { await change(choice.component.id, linked: true) }
                            } label: {
                                Text.shell("Link a record")
                            }
                            .buttonStyle(.actionCapsule)
                            .disabled(saving || hidden)
                            .nativeWriteControl()
                        }
                    }
                }
                Toggle(isOn: $showsAll) { Text.shell("Show all records") }
                    .accessibilityIdentifier("native.subscription.payments.all")
            } header: {
                Text.shell("Records to link")
            } footer: {
                if !showsAll { Text.shell("Records with this payee, or with the price of the subscription.") }
            }
        }

        private func plan(in book: LedgerBook) -> SubscriptionPlan? {
            book.planning.subscriptions.first {
                $0.subscription.id == owner && $0.subscription.metadata.state.hasFinancialEffect
            }
        }

        private func change(_ component: EntityID<EventComponent>, linked: Bool) async {
            guard !saving, let book = ledger.book, let original = plan(in: book) else { return }
            saving = true
            defer { saving = false }
            let instant = ledger.instant(referenceDate)
            guard
                let edited = original.changingChargeLinkIfAvailable(
                    component, linked: linked, book: book, on: today, at: instant)
            else { failed = true; return }
            failed = await !NativeSubscriptionQuickSave.save(
                edited, original: original, ledger: ledger, today: today, at: instant)
        }
    }
#endif
