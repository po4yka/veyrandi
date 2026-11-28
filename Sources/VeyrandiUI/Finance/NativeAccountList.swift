#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAccountList<Lead: View, Supplementary: View>: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let root: RootDestination
        private let onRoot: Bool
        private let referenceDay: FinancialDate?
        private let lead: Lead
        private let supplementary: Supplementary
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @State private var addingAccount = false

        init(
            root: RootDestination, onRoot: Bool = false, cutoff: FinancialDate? = nil, @ViewBuilder lead: () -> Lead,
            @ViewBuilder supplementary: () -> Supplementary
        ) {
            self.root = root; self.onRoot = onRoot; referenceDay = cutoff
            self.lead = lead(); self.supplementary = supplementary()
        }

        var body: some View {
            let cutoff = referenceDay ?? NativeFinancialDay.current(referenceDate)
            List {
                if root == .capital { NativeRootHeader() }
                Group {
                    lead
                    Section {
                        if let book = ledger.book {
                            ForEach(NativeAccountOrderSheet.orderedUnits(book), id: \.id) { unit in
                                Button {
                                    shell.open(
                                        .accountUnit(
                                            root: root, spaceID: ledger.spaceID.rawValue, unitID: unit.id.rawValue))
                                } label: {
                                    HStack {
                                        NativeAccountRow(book: book, unit: unit, cutoff: cutoff)
                                        Image(systemName: "chevron.forward")
                                            .font(.caption).foregroundStyle(Lumen.secondaryInk).accessibilityHidden(
                                                true)
                                    }
                                    .frame(minHeight: 44).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("native.account.\(unit.id.rawValue.uuidString)")
                            }
                        }
                    } header: {
                        Text.shell("Accounts").foregroundStyle(Lumen.secondaryInk)
                    } footer: {
                        NativeBalanceDate(cutoff: cutoff)
                    }
                    supplementary
                    if root != .capital { accountCommands }
                }
                .lumenListRows(onRoot)
            }
            .accessibilityIdentifier("native.accounts")
            .sheet(isPresented: $addingAccount) {
                NativeSetupView(purpose: .additionalAccount, onAccepted: { addingAccount = false })
            }
        }

        private var accountCommands: some View {
            Section {
                Button {
                    addingAccount = true
                } label: {
                    Text.shell("Add account")
                }
                .accessibilityIdentifier("native.accounts.add").nativeWriteControl()
                if (ledger.book?.accounts.count ?? 0) > 1 { NativeAccountReorderButton() }
            }
        }
    }

    extension NativeAccountList where Lead == EmptyView {
        init(
            root: RootDestination, cutoff: FinancialDate? = nil, @ViewBuilder supplementary: () -> Supplementary
        ) {
            self.init(root: root, cutoff: cutoff, lead: { EmptyView() }, supplementary: supplementary)
        }
    }

    struct NativeAccountRow: View {
        let book: LedgerBook
        let unit: AccountUnit
        let cutoff: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

        private var account: Account? { book.accounts.first { $0.id == unit.account.id } }

        var body: some View {
            Group {
                if textSize.isAccessibilitySize {
                    stacked
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            identity.fixedSize(horizontal: true, vertical: true)
                            Spacer()
                            amount.fixedSize(horizontal: true, vertical: true)
                        }
                        stacked
                    }
                }
            }
            .font(.body)
            .accessibilityElement(children: .combine)
        }

        private var identity: some View {
            VStack(alignment: .leading) {
                Text(verbatim: rowName)
                if !hidden {
                    Text(verbatim: unit.currency.code).font(.caption).foregroundStyle(
                        Color("ShellSecondaryLabel", bundle: .module))
                }
                if account?.inclusion.inTotals == false {
                    Text.shell("Not in totals").font(.caption).foregroundStyle(
                        Color("ShellSecondaryLabel", bundle: .module))
                }
            }
        }

        private var stacked: some View {
            VStack(alignment: .leading) {
                identity
                ViewThatFits(in: .horizontal) {
                    amount.fixedSize(horizontal: true, vertical: true)
                    ScrollView(.horizontal) {
                        amount.fixedSize(horizontal: true, vertical: true)
                    }
                    .scrollIndicators(.hidden)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: amountLabel))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var amountLabel: String {
            let localizer = Localizer(locale: locale)
            if hidden { return localizer("Amounts are hidden") }
            return balance.map { localizer.money($0) } ?? localizer("Unavailable")
        }

        private var rowName: String {
            guard hidden else { return account?.name ?? unit.currency.code }
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }

        @ViewBuilder private var amount: some View {
            if hidden {
                Text(HeroFigure.parts(for: .hidden(unit.currency), locale: locale))
                    .accessibilityLabel(Text.shell("Amounts are hidden"))
            } else if let money = balance {
                Text(verbatim: Localizer(locale: locale).money(money))
                    .monospacedDigit().lineLimit(1)
                    .accessibilityIdentifier("native.account.balance")
            } else {
                Text.shell("Unavailable")
            }
        }

        private var balance: Money? {
            guard let day = cutoff else { return nil }
            let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
            return book.anchoredBalanceIfAvailable(for: reference, asOf: day)
        }
    }

    struct NativeBalanceDate: View {
        let cutoff: FinancialDate?
        var body: some View {
            if let cutoff, let date = NativeFinancialDay.display(cutoff) {
                HStack {
                    Text.shell("Balance as of")
                    Text(date, format: .dateTime.year().month().day())
                }
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.account.balanceDate")
            }
        }
    }

    enum NativeFinancialDay {
        static func current(_ reference: Date? = nil) -> FinancialDate? {
            from(reference ?? Date())
        }

        static func instant(_ reference: Date? = nil) -> Date {
            reference ?? Date()
        }

        static func from(_ date: Date) -> FinancialDate? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return FinancialDate.ifValid(year: year, month: month, day: day)
        }

        static func display(_ day: FinancialDate) -> Date? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
        }
    }
#endif
