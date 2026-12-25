#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeChallengePage: View {
        let session: NativePurchaseSession
        let id: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var editing = false

        private var challenge: NativeSpendingChallenge? { session.book.challenges.first { $0.id == id } }
        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        var body: some View {
            LumenList {
                if let challenge, let read = ledger.financialRead,
                    let today = ledger.financialDay(referenceDate)
                {
                    let book = read.ledger
                    Section {
                        Text(verbatim: "\(text.day(challenge.period.start)) – \(text.day(challenge.period.end))")
                        NativeChallengeStatusText(session: session, challenge: challenge, read: read, today: today)
                        let expenses =
                            NativeChallenges.expensesIfAvailable(challenge, ledger: book, through: today)
                        NavigationLink {
                            NativeOverviewSourceRecords(eventIDs: Set(expenses.map(\.event)), title: "Source records")
                        } label: {
                            Text.shell("Records that count: \(expenses.count)")
                        }
                        .accessibilityIdentifier("native.purchases.challenge.records")
                    }
                    days(challenge, book: book, today: today)
                } else {
                    Text.shell("Unavailable")
                }
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(challenge?.name ?? "", hidden: hidden)))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editing = true
                    } label: {
                        Text.shell("Edit")
                    }
                    .disabled(challenge == nil)
                    .accessibilityIdentifier("native.purchases.challenge.edit").nativeWriteControl()
                }
            }
            .sheet(isPresented: $editing) {
                if let challenge { NativeChallengeForm(session: session, original: challenge, now: ledger.now()) }
            }
            .accessibilityIdentifier("native.purchases.challenge.page")
        }

        @ViewBuilder private func days(
            _ challenge: NativeSpendingChallenge, book: LedgerBook, today: FinancialDate
        ) -> some View {
            let states =
                NativeChallenges.daysIfAvailable(
                    challenge, ledger: book, captures: session.book.captures, today: today) ?? []
            Section {
                ForEach(states, id: \.day) { item in
                    LabeledContent {
                        state(item.state)
                    } label: {
                        Text(verbatim: text.day(item.day))
                    }
                }
            } header: {
                Text.shell("Days")
            }
        }

        private func state(_ state: NativeChallengeDay) -> some View {
            let (title, symbol): (LocalizedStringKey, String) =
                switch state {
                case .avoided: ("No spending", "circle")
                case .consumed: ("Spending", "circle.fill")
                case .unknown: ("Draft to review", "questionmark.circle")
                case .upcoming: ("Upcoming", "circle.dotted")
                }
            return Label {
                Text.shell(title)
            } icon: {
                Image(systemName: symbol).accessibilityHidden(true)
            }
            .labelStyle(.titleAndIcon)
        }
    }
#endif
