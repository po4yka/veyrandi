#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAnalyticsFilterSheet: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @State private var start: Date
        @State private var end: Date

        init(session: NativeAnalyticsSession, now: Date) {
            self.session = session
            _start = State(initialValue: now)
            _end = State(initialValue: now)
        }

        private var custom: Binding<Bool> {
            Binding(
                get: { session.filter.period != nil },
                set: { isCustom in
                    session.select(period: isCustom ? range : nil)
                })
        }

        private var range: FinancialDateRange? {
            guard let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end) else {
                return nil
            }
            return FinancialDateRange.ifValid(start: first, end: last)
        }

        var body: some View {
            NavigationStack {
                stackContent
            }
        }

        @ViewBuilder private var stackContent: some View {
            LumenForm {
                Section {
                    Toggle(isOn: custom) { Text.shell("Custom range") }
                        .accessibilityIdentifier("native.analytics.filter.custom")
                    if session.filter.period != nil {
                        DatePicker(selection: $start, displayedComponents: .date) { Text.shell("Start date") }
                        DatePicker(selection: $end, in: start..., displayedComponents: .date) {
                            Text.shell("End date")
                        }
                    }
                }
                Section {
                    LumenPicker(selection: session.accountSelection) {
                        Text.shell("All accounts").tag(EntityID<Account>?.none)
                        ForEach(ledger.book?.accounts ?? [], id: \.id) { account in
                            Text(verbatim: NativeNameMask.name(account.name, hidden: hidden)).tag(
                                EntityID<Account>?.some(account.id))
                        }
                    } label: {
                        Text.shell("Account")
                    }
                    .accessibilityIdentifier("native.analytics.filter.accountPicker")
                    LumenPicker(selection: session.categorySelection) {
                        Text.shell("All categories").tag(EntityID<VeyrandiCore.Category>?.none)
                        ForEach(ledger.book?.catalog.categories ?? [], id: \.id) { category in
                            Text(verbatim: NativeNameMask.name(category.name, hidden: hidden)).tag(
                                EntityID<VeyrandiCore.Category>?.some(category.id))
                        }
                    } label: {
                        Text.shell("Category")
                    }
                    .accessibilityIdentifier("native.analytics.filter.categoryPicker")
                }
            }
            .lumenSheetTitle("Filters")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }
                }
            }
            .onAppear(perform: adoptDates)
            .onChange(of: start) {
                if end < start { end = start }
                if session.filter.period != nil { session.select(period: range) }
            }
            .onChange(of: end) { if session.filter.period != nil { session.select(period: range) } }

        }

        private func adoptDates() {
            let now = ledger.instant(referenceDate)
            if let period = session.filter.period ?? session.report?.covered,
                let first = NativeFinancialDay.display(period.start), let last = NativeFinancialDay.display(period.end)
            {
                start = first; end = last
            } else {
                start = now; end = now
            }
        }
    }
#endif
