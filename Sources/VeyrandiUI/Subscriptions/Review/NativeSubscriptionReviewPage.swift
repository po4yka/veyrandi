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
        @State private var answering: EntityID<Subscription>?
        @State private var failed: EntityID<Subscription>?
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
            .onChange(of: Inputs(generation: ledger.book?.generation, today: today), initial: true) {
                if answering == nil { reload() }
            }
            .sheet(item: $lifecycle) { route in
                NativeSubscriptionLifecycleForm(original: route.original, choice: route.choice, day: route.day)
            }
            .nativeChangeHaptic(.success, on: saves)
        }

        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        private var names: NativeSubscriptionNames {
            .init(numbers: NativePlanNumbers(hidden ? ledger.book?.planning : nil), hidden: hidden, locale: locale)
        }

        @ViewBuilder private func sections(
            _ model: NativeSubscriptionReviewModel, book: LedgerBook, today: FinancialDate
        ) -> some View {
            let names = self.names
            if !model.usages.isEmpty {
                Section {
                    NativeSubscriptionReviewCard(
                        model: model, names: names, today: today, answering: answering, failed: failed, saves: saves,
                        selection: $selection, answer: answer, close: close)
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

        private func reload() {
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) { load() }
        }

        private func answer(_ usage: NativeSubscriptionUsage, inUse: Bool) {
            guard answering == nil, !ledger.isSaving, let today else { return }
            let shown = selection
            answering = usage.id
            failed = nil
            Task {
                let saved = await NativeSubscriptionQuickSave.answerUsage(
                    usage.plan, inUse: inUse, ledger: ledger, today: today, at: ledger.instant(referenceDate))
                guard saved else { return keepQuestion(usage.id) }
                withAnimation(reduceMotion ? nil : Motion.settle(Motion.long)) {
                    load()
                    if selection == shown {
                        selection = names.ordered(model?.usages ?? [], by: \.id).question(after: usage.id)?.id
                    }
                }
                saves += 1
                try? await Task.sleep(for: Motion.long)
                answering = nil
                reload()
            }
        }

        private func keepQuestion(_ id: EntityID<Subscription>) {
            failed = id
            answering = nil
            reload()
            AccessibilityNotification.Announcement(
                Localizer(locale: locale)("Could not save the answer. Try again.")
            ).post()
        }

        private func close(_ id: EntityID<Subscription>, _ choice: SubscriptionLifecycleChoice) {
            guard let plan = model?.usages.first(where: { $0.id == id })?.plan, let today else { return }
            lifecycle = .init(original: plan, choice: choice, day: today)
        }
    }
#endif
