#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePurchaseReviewSection: View {
        let session: NativePurchaseSession
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency

        var body: some View {
            Section {
                if due.isEmpty { Text.shell("No purchase to review now.") }
                ForEach(due) { purchase in
                    VStack(alignment: .leading, spacing: 6) {
                        Button {
                            present(.review(purchase))
                        } label: {
                            LabeledContent {
                                Text(verbatim: text.money(purchase.amount)).monospacedDigit().foregroundStyle(
                                    Lumen.secondaryInk)
                            } label: {
                                Text(verbatim: purchase.title)
                                Text(verbatim: text.day(purchase.day))
                            }
                        }
                        HStack {
                            ForEach(NativeWorthAnswer.allCases, id: \.self) { answer in
                                Button {
                                    Task { await self.answer(purchase.event, answer) }
                                } label: {
                                    Text.shell(answer.label)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                    .accessibilityIdentifier("native.purchases.review.\(purchase.event.rawValue.uuidString)")
                }
                ForEach(returns) { reminder in
                    LabeledContent {
                        remindLine(reminder)
                    } label: {
                        Text(verbatim: NativePurchaseCatalog.title(of: reminder.event, in: ledger.book))
                        Text.shell("Return by \(text.day(reminder.returnBy))")
                    }
                }
            } header: {
                Text.shell("Was it worth it?")
            } footer: {
                Text.shell(
                    "Purchases from the waiting list, and purchases of \(minimum) or more in the categories you chose."
                )
            }
        }

        @ViewBuilder private func remindLine(_ reminder: NativeReturnReminder) -> some View {
            let hour = Calendar.current.component(.hour, from: NativeFinancialDay.instant(referenceDate))
            if let today, NativePurchaseReviews.reminderPassed(reminder, today: today, hour: hour) {
                Text.shell("Reminder time passed")
            } else {
                Text.shell("Remind on \(text.day(reminder.remindOn))")
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }
        private var minimum: String {
            NativePurchaseAmountInput.reviewMinimum(
                reportingCurrency: currency?.value?.reportingCurrency, locale: locale)
        }
        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }

        private var due: [NativeReviewablePurchase] {
            guard let book = ledger.book, let today else { return [] }
            do {
                return try NativePurchaseReviews.due(
                    ledger: book, book: session.book, reportingCurrency: currency?.value?.reportingCurrency,
                    rates: currency?.value?.activeRates ?? [], today: today)
            } catch {
                NativeFailureLog.record("purchase reviews due", error)
                return []
            }
        }

        private var returns: [NativeReturnReminder] {
            guard let book = ledger.book, let today else { return [] }
            do {
                return try NativePurchaseReviews.returnReminders(ledger: book, book: session.book, today: today)
            } catch {
                NativeFailureLog.record("purchase return reminders", error)
                return []
            }
        }

        private func answer(_ event: EntityID<LedgerEvent>, _ answer: NativeWorthAnswer) async {
            guard let today else { return }
            await session.update { book in
                var review = book.review(for: event)
                review.answer = answer
                review.answeredOn = today
                book.update(review)
            }
        }
    }

    struct NativePurchaseReviewSheet: View {
        let session: NativePurchaseSession
        let purchase: NativeReviewablePurchase
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var review: NativePurchaseReview?
        @State private var hasReturn = false
        @State private var returnBy = Date()
        @State private var failure: LocalizedStringKey?

        var body: some View {
            NavigationStack {
                LumenForm {
                    if let binding = Binding($review) {
                        Picker(selection: binding.answer) {
                            Text.shell("Not answered").tag(NativeWorthAnswer?.none)
                            ForEach(NativeWorthAnswer.allCases, id: \.self) {
                                Text.shell($0.label).tag(Optional($0))
                            }
                        } label: {
                            Text.shell("Was it worth it?")
                        }
                        TextField(text: binding.reason) { Text.shell("Reason").foregroundStyle(Lumen.secondaryInk) }
                        Toggle(isOn: $hasReturn) { Text.shell("Return window") }
                        if hasReturn {
                            DatePicker(selection: $returnBy, displayedComponents: .date) { Text.shell("Return by") }
                        }
                        refundToggle(binding)
                    }
                    if let failure { Text.shell(failure) }
                    refunds
                }
                .navigationTitle(Text(verbatim: purchase.title))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await save() }
                        } label: {
                            Text.shell("Save")
                        }
                        .disabled(session.isSaving)
                    }
                }
                .onAppear(perform: load)
            }
        }

        private func refundToggle(_ binding: Binding<NativePurchaseReview>) -> some View {
            let recorded = ledger.book.map { !$0.linkedRecords(of: purchase.event).isEmpty } ?? false
            return Toggle(
                isOn: Binding(
                    get: { recorded || binding.wrappedValue.isRefunded }, set: { binding.wrappedValue.refunded = $0 })
            ) {
                Text.shell("Refunded")
            }
            .disabled(recorded || binding.wrappedValue.refunds.isEmpty == false)
        }

        @ViewBuilder private var refunds: some View {
            if review?.refunded == false { NativeRefundSection(session: session, event: purchase.event) }
            if let refunds = review?.refunds, !refunds.isEmpty {
                Text.shell("Recorded refunds: \(refunds.count)")
            }
            if !hidden, let excess = overRefund {
                LabeledContent {
                    Text(verbatim: Localizer(locale: locale).money(excess)).monospacedDigit()
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Over-refund")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.purchases.review.overRefund")
            }
        }

        private var overRefund: Money? {
            guard let book = ledger.book, let event = book.events.first(where: { $0.id == purchase.event }) else {
                return nil
            }
            do {
                return try NativePurchaseRefund.overRefund(
                    of: event, earlier: session.book.review(for: purchase.event).refunds, in: book)
            } catch {
                NativeFailureLog.record("purchase over refund", error)
                return nil
            }
        }

        private func load() {
            let stored = session.book.review(for: purchase.event)
            review = stored
            hasReturn = stored.returnBy != nil
            returnBy = stored.returnBy.flatMap(NativeFinancialDay.display) ?? NativeFinancialDay.instant(referenceDate)
        }

        private func save() async {
            guard var review, let event = ledger.book?.events.first(where: { $0.id == purchase.event }) else { return }
            let today = NativeFinancialDay.current(referenceDate)
            if review.answer != nil, review.answeredOn == nil { review.answeredOn = today }
            review.refunds = session.book.review(for: purchase.event).refunds
            let day = hasReturn ? NativeFinancialDay.from(returnBy) : nil
            if let day, day < event.dates.financialDate {
                failure = "A return date cannot be before the purchase."
                return
            }
            let saved = await session.update { book in
                book.update(review)
                try NativePurchaseReviews.setReturnBy(day, for: event, in: &book)
            }
            if saved { dismiss() } else { failure = "Could not save. Your last change was not kept. Try again." }
        }
    }

    extension NativeWorthAnswer {
        var label: LocalizedStringKey {
            switch self {
            case .worthIt: "Worth it"
            case .notSure: "Not sure"
            case .notWorthIt: "Not worth it"
            }
        }
    }
#endif
