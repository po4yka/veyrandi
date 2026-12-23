#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionReviewPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var model: NativeSubscriptionReviewModel?
        @State private var selection: EntityID<Subscription>?
        @State private var answering = false
        @State private var answerFailed = false
        @State private var saves = 0
        @State private var lifecycle: SubscriptionLifecycleRoute?

        private struct Inputs: Equatable {
            let generation: Revision?
            let today: FinancialDate?
        }

        var body: some View {
            LumenList {
                if let model, let book = ledger.book, let today {
                    if model.usages.isEmpty, model.checks.isEmpty {
                        empty
                    } else {
                        sections(model, book: book, today: today)
                    }
                } else {
                    Text.shell("Unavailable")
                }
            }
            .accessibilityIdentifier("native.subscription.review")
            .navigationTitle(Text.shell("Review subscriptions"))
            .toolbarTitleDisplayMode(.inline)
            .task(id: Inputs(generation: ledger.book?.generation, today: today)) {
                if !answering { load() }
            }
            .sheet(item: $lifecycle) { route in
                NativeSubscriptionLifecycleForm(original: route.original, choice: route.choice, day: route.day)
            }
            .nativeChangeHaptic(.success, on: saves)
        }

        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        @ViewBuilder private func sections(
            _ model: NativeSubscriptionReviewModel, book: LedgerBook, today: FinancialDate
        ) -> some View {
            let names = NativeSubscriptionNames(
                numbers: NativePlanNumbers(hidden ? book.planning : nil), hidden: hidden, locale: locale)
            if !model.usages.isEmpty {
                Section {
                    NativeSubscriptionReviewCard(
                        model: model, names: names, today: today, failed: answerFailed, selection: $selection,
                        answer: answer, close: close)
                }
                NativeSubscriptionTimelineSection(model: model, names: names, accounts: book.accounts) { id in
                    .subscription(root: .planning, spaceID: ledger.spaceID.rawValue, ownerID: id.rawValue)
                }
            }
            NativeSubscriptionChargeCheckSection(checks: model.checks, names: names)
            NativeSubscriptionSavingsSections(model: model, names: names, accounts: book.accounts, today: today)
        }

        private var empty: some View {
            ContentUnavailableView {
                Label {
                    Text.shell("Nothing to decide in the next 60 days.")
                } icon: {
                    Image(systemName: "checkmark.circle")
                }
            } actions: {
                NavigationLink(value: ShellRoute.subscriptions(root: .planning, spaceID: ledger.spaceID.rawValue)) {
                    Text.shell("All subscriptions")
                }
                .buttonStyle(.actionCapsule)
            }
            .lumenOpenRows()
        }

        private func load() {
            guard let book = ledger.book, let today else { model = nil; return }
            model = NativeSubscriptionReviewModel.ifAvailable(book: book, today: today)
        }

        private func answer(_ usage: NativeSubscriptionUsage, inUse: Bool) {
            guard !answering, !ledger.isSaving, let today else { return }
            answering = true
            Task {
                let saved = await NativeSubscriptionQuickSave.answerUsage(
                    usage.plan, inUse: inUse, ledger: ledger, today: today, at: ledger.instant(referenceDate))
                withAnimation(Motion.settle(reduceMotion ? Motion.reduced : Motion.long)) {
                    load()
                    answerFailed = !saved
                    if saved { selection = model?.question(after: usage.id)?.id }
                }
                if saved { saves += 1 }
                answering = false
            }
        }

        private func close(_ id: EntityID<Subscription>, _ choice: SubscriptionLifecycleChoice) {
            guard let plan = model?.usages.first(where: { $0.id == id })?.plan, let today else { return }
            lifecycle = .init(original: plan, choice: choice, day: today)
        }
    }
#endif
