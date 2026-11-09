#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The facts of the review page, built once for each accepted book and day.
    struct NativeSubscriptionReviewModel {
        let decisions: [SubscriptionDecisionPoint]
        let checks: [SubscriptionChargeCheck]
        let usageDue: [SubscriptionPlan]
        let couldSave: [SubscriptionCostLine]
        let overlaps: [SubscriptionOverlap]
        let exposure: [SubscriptionExposure]
        let reminders: [NativeSubscriptionReminder]

        init(book: LedgerBook, today: FinancialDate) throws {
            let plans = book.planning.subscriptions
            decisions = try SubscriptionDecisionPoints.evaluate(plans, accounts: book.accounts, today: today)
            checks = try SubscriptionChargeChecks.evaluate(plans, ledger: book, today: today)
            usageDue = SubscriptionPortfolio.dueForUsageReview(plans, today: today)
            couldSave = try SubscriptionPortfolio.couldSave(plans, today: today)
            overlaps = try SubscriptionPortfolio.overlaps(plans, today: today)
            exposure = try SubscriptionPortfolio.exposure(plans, accounts: book.accounts, today: today)
            reminders = try NativeSubscriptionReminders.schedule(plans, today: today)
        }
    }

    /// Review subscriptions: what to decide in the next 60 days, this month's charges against the records, the
    /// usage question, possible savings, overlaps, paying accounts, and reminders. Nothing here changes a charge.
    struct NativeSubscriptionReviewPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var model: NativeSubscriptionReviewModel?
        @State private var answering: Set<EntityID<Subscription>> = []
        @State private var answerFailed = false

        private struct Inputs: Equatable {
            let generation: Revision?
            let today: FinancialDate?
        }

        var body: some View {
            List {
                if let model, let book = ledger.book {
                    NativeSubscriptionDecisionSection(points: model.decisions, accounts: book.accounts)
                    NativeSubscriptionChargeCheckSection(checks: model.checks)
                    usageSection(model.usageDue)
                    NativeSubscriptionSavingsSections(model: model, accounts: book.accounts)
                } else {
                    Text.shell("Unavailable")
                }
            }
            .accessibilityIdentifier("native.subscription.review")
            .navigationTitle(Text.shell("Review subscriptions"))
            .toolbarTitleDisplayMode(.inline)
            .task(id: Inputs(generation: ledger.book?.generation, today: today)) {
                guard let book = ledger.book, let today else { model = nil; return }
                model = try? NativeSubscriptionReviewModel(book: book, today: today)
            }
        }

        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }

        @ViewBuilder private func usageSection(_ due: [SubscriptionPlan]) -> some View {
            if !due.isEmpty {
                Section {
                    ForEach(due, id: \.subscription.id) { plan in
                        HStack {
                            Text(verbatim: plan.subscription.name)
                            Spacer()
                            Button {
                                answer(plan, inUse: true)
                            } label: {
                                Text.shell("Yes")
                            }
                            .buttonStyle(.bordered)
                            Button {
                                answer(plan, inUse: false)
                            } label: {
                                Text.shell("No")
                            }
                            .buttonStyle(.bordered)
                        }
                        .disabled(answering.contains(plan.subscription.id))
                        .accessibilityIdentifier(
                            "native.subscription.usage.\(plan.subscription.id.rawValue.uuidString)")
                    }
                    if answerFailed { Text.shell("Could not save the answer. Try again.") }
                } header: {
                    Text.shell("Still using these?")
                } footer: {
                    Text.shell(
                        "An answer does not pause or cancel a subscription. A no adds its yearly cost to Could save.")
                }
            }
        }

        private func answer(_ plan: SubscriptionPlan, inUse: Bool) {
            guard let today else { return }
            answering.insert(plan.subscription.id)
            Task {
                let saved = await NativeSubscriptionQuickSave.answerUsage(
                    plan, inUse: inUse, ledger: ledger, today: today, at: NativeFinancialDay.instant(referenceDate))
                answerFailed = !saved
                answering.remove(plan.subscription.id)
            }
        }
    }
#endif
