#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTripLargeExpenseRow: View {
        let expense: NativeTripLargeExpense
        let today: FinancialDate?
        let estimated: Bool
        let open: () -> Void
        @Figures private var figures

        var body: some View {
            let amount = figures.tripAmount(expense.amount, on: today, estimated: estimated)
            Button(action: open) {
                VStack(alignment: .leading, spacing: 4) {
                    LabeledContent {
                        Text(verbatim: amount.shown).foregroundStyle(Lumen.secondaryInk)
                            .accessibilityLabel(Text(verbatim: amount.spoken))
                    } label: {
                        Text.shell("Large expense today")
                    }
                    Text.shell(expense.isEven ? "Evenly over the days left" : "Today only")
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                .frame(minHeight: 44)
                .accessibilityElement(children: .combine)
            }
            .accessibilityIdentifier("native.overview.trip.large").nativeWriteControl()
        }
    }

    struct NativeTripLargeExpenseSheet: View {
        let trip: NativeOverviewTrip
        let expense: NativeTripLargeExpense
        let estimated: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @Figures private var figures
        @State private var evenly: Bool
        @State private var failed = false

        init(trip: NativeOverviewTrip, expense: NativeTripLargeExpense, estimated: Bool) {
            self.trip = trip
            self.expense = expense
            self.estimated = estimated
            _evenly = State(initialValue: expense.isEven)
        }

        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        var body: some View {
            NavigationStack {
                LumenList {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Section {
                            row(
                                "Large expense today",
                                figures.tripAmount(expense.amount, on: today, estimated: estimated))
                        }
                        Section { option("Today only", expense.todayOnly, even: false) }
                        Section {
                            option("Evenly over the days left", expense.evenly, even: true)
                        } footer: {
                            Text.shell(
                                "The budget stays the same. Only the amounts for today and the later days change.")
                        }
                        if failed { Text.shell("The change could not be saved. Try again.") }
                    }
                }
                .navigationTitle(Text.shell("Expense"))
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
                        .disabled(content?.isSaving != false || hidden)
                        .accessibilityIdentifier("native.overview.trip.large.save")
                    }
                }
            }
        }

        private func option(_ title: LocalizedStringKey, _ after: NativeTripDay, even: Bool) -> some View {
            Button {
                evenly = even
            } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text.shell(title).font(Font.allo(.body, weight: .medium))
                        Spacer()
                        if evenly == even {
                            Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true)
                        }
                    }
                    row("Available today", change(expense.before.available, after.available))
                    if let over = after.over {
                        let amount = figures.tripAmount(over, on: today, estimated: estimated)
                        Text.shell("Over today by \(amount.shown)").foregroundStyle(Lumen.overspend)
                            .accessibilityLabel(Text.shell("Over today by \(amount.spoken)"))
                    }
                    if let before = expense.before.later, let later = after.later {
                        row("Each later day", change(before, later))
                    }
                }
                .foregroundStyle(Color.primary)
                .contentShape(.rect)
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(evenly == even ? .isSelected : [])
            .accessibilityIdentifier(even ? "native.overview.trip.large.even" : "native.overview.trip.large.today")
        }

        private func row(_ title: LocalizedStringKey, _ amount: (shown: String, spoken: String)) -> some View {
            LabeledContent {
                Text(verbatim: amount.shown).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                    .accessibilityLabel(Text(verbatim: amount.spoken))
            } label: {
                Text.shell(title)
            }
        }

        private func change(_ before: Money, _ after: Money) -> (shown: String, spoken: String) {
            let old = figures.tripAmount(before, on: today, estimated: estimated)
            let new = figures.tripAmount(after, on: today, estimated: estimated)
            return (
                [old.shown, new.shown].joinedByArrow(in: figures.localizer.locale),
                figures.localizer("From \(old.spoken) to \(new.spoken)")
            )
        }

        private func save() async {
            guard evenly != expense.isEven else { dismiss(); return }
            guard let content, let read = ledger.financialRead, let revision = content.value?.revision,
                let current = content.value?.trips.first(where: { $0.id == trip.id }),
                let proposed = current.countingIfAvailable(expense.id, evenly: evenly),
                await content.saveTrip(proposed, read: read, expectedRevision: revision)
            else { failed = true; return }
            dismiss()
        }
    }
#endif
