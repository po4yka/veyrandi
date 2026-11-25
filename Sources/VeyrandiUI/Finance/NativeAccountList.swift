#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAccountList<Lead: View, Supplementary: View>: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let root: RootDestination
        /// True on the Capital root, which has the aurora: its rows get the veil. The pushed account list keeps the
        /// system rows.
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
                                            .font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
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
                    // Capital holds these commands in its More menu.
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
                // A scroll view is its own accessibility container, so the row's combine would drop the amount.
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
                (try? NativeAccountUnitLabel.text(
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
            guard let read = try? book.balance(for: reference, asOf: day) else { return nil }
            if case .anchored(let money) = read.basis { return money }
            return nil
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
                .foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.account.balanceDate")
            }
        }
    }

    enum NativeFinancialDay {
        /// Today, or the reference day of the example data (`nativeOverviewReferenceDate`) when one is set.
        static func current(_ reference: Date? = nil) -> FinancialDate? {
            from(reference ?? Date())
        }

        /// The clock of a reviewed command. It always falls on the day that `current` returns: a reviewed command
        /// must be saved on its cutoff day, and the example data has a fixed day.
        static func instant(_ reference: Date? = nil) -> Date {
            reference ?? Date()
        }

        static func from(_ date: Date) -> FinancialDate? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return try? FinancialDate(year: year, month: month, day: day)
        }

        static func display(_ day: FinancialDate) -> Date? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
        }
    }

    struct NativeAccountDetail: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let spaceID: UUID
        let unitID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeWindowWidth) private var windowWidth
        @State private var sheet: NativeAccountPageSheet?
        @State private var add: AddSheet.InitialSource?
        /// `nil` until the first result for the current key, and while the window is too narrow for the history.
        @State private var balanceHistory: NativeBalanceHistoryLoad?

        private var isWideEnoughForHistory: Bool { windowWidth >= NativeBalanceHistorySection.minimumWindowWidth }

        /// Everything the balance history is built from: the read basis, the unit, today, the locale of the spoken
        /// text, and whether the window is wide enough to show the history at all.
        private struct HistoryKey: Equatable {
            let basis: CalculationReadBasis?
            let unit: UUID
            let today: FinancialDate?
            let locale: Locale
            let isWide: Bool
        }

        private var resolved: (LedgerBook, AccountUnit)? {
            guard spaceID == ledger.spaceID.rawValue, let book = ledger.book else { return nil }
            guard let unit = book.units.first(where: { $0.id.rawValue == unitID }) else { return nil }
            return (book, unit)
        }

        private var correctionSource: NativeAccountCorrectionSource? {
            guard let read = ledger.financialRead, let (book, unit) = resolved,
                let account = book.accounts.first(where: { $0.id == unit.account.id }),
                let opening = book.openings.first(where: { $0.accountUnit.id == unit.id })
            else { return nil }
            return .init(account: account, opening: opening, read: read)
        }

        var body: some View {
            Group {
                if let (book, unit) = resolved {
                    detail(book: book, unit: unit)
                } else {
                    ContentUnavailableView {
                        Label {
                            Text.shell("This account is no longer available.")
                        } icon: {
                            Image(systemName: "exclamationmark.circle")
                        }
                    }
                }
            }
            .lumenPage()
            .navigationTitle(Text(verbatim: title)).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.account.detail")
            .toolbar {
                if correctionSource != nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            sheet = .edit
                        } label: {
                            Text.shell("Edit")
                        }
                        .accessibilityIdentifier("native.account.edit").nativeWriteControl()
                    }
                }
                if let (book, unit) = resolved, let account = book.accounts.first(where: { $0.id == unit.account.id }) {
                    ToolbarItem(placement: .primaryAction) {
                        NativeAccountMoreMenu(
                            account: account, unit: unit, statement: statement(book: book, unit: unit), sheet: $sheet)
                    }
                }
            }
            .sheet(item: $sheet) { sheet in
                switch sheet {
                case .edit:
                    if let source = correctionSource { NativeAccountCorrectionForm(source: source, locale: locale) }
                case .reconcile:
                    if let (_, unit) = resolved { NativeAccountReconcileSheet(unit: unit) }
                case .unit:
                    if let (book, unit) = resolved,
                        let account = book.accounts.first(where: { $0.id == unit.account.id })
                    {
                        NativeAccountUnitSheet(account: account)
                    }
                }
            }
            .nativeAddSheet(
                isPresented: Binding(get: { add != nil }, set: { if !$0 { add = nil } }), initial: add)
        }

        /// The list of the account. The balance history shows only on a wide page and only after its result, and it
        /// is built only then (see `HistoryKey`).
        private func detail(book: LedgerBook, unit: AccountUnit) -> some View {
            let cutoff = NativeFinancialDay.current(referenceDate)
            let historyKey = HistoryKey(
                basis: ledger.financialRead?.basis, unit: unitID, today: cutoff, locale: locale,
                isWide: isWideEnoughForHistory)
            return List {
                Group {
                    NativeTitleChip(chip: .init(kind: .account, name: accountName(book: book, unit: unit)))
                    Section {
                        NativeAccountRow(book: book, unit: unit, cutoff: cutoff)
                    } footer: {
                        NativeBalanceDate(cutoff: cutoff)
                    }
                    if let opening = book.openings.first(where: { $0.accountUnit.id == unit.id }) {
                        openingSection(opening, unit: unit)
                    }
                    if book.accounts.first(where: { $0.id == unit.account.id })?.metadata.state.isActive == true {
                        NativeAccountRecordsSection(
                            book: book, unit: unit, deficit: deficit(book: book, unit: unit), add: $add)
                    }
                    if isWideEnoughForHistory, let balanceHistory {
                        NativeBalanceHistorySection(load: balanceHistory)
                    }
                }
                .lumenListRows()
            }
            .task(id: historyKey) {
                await loadBalanceHistory(historyKey)
            }
        }

        /// The amount that brings a balance below zero back to zero; nil for zero or more, or an unknown balance.
        private func deficit(book: LedgerBook, unit: AccountUnit) -> Money? {
            guard let today = NativeFinancialDay.current(referenceDate),
                let balance = try? book.balance(for: .init(spaceID: book.spaceID, id: unit.id), asOf: today),
                case .anchored(let value) = balance.basis, value.isNegative
            else { return nil }
            return try? value.negated()
        }

        /// Hidden amounts share no statement. The statement is built only when the person shares it.
        private func statement(book: LedgerBook, unit: AccountUnit) -> NativePDFDocument? {
            guard !hidden, let today = NativeFinancialDay.current(referenceDate) else { return nil }
            return .statement(
                unit, book: book, accountName: accountName(book: book, unit: unit), through: today, locale: locale)
        }

        private func openingSection(_ opening: AccountOpening, unit: AccountUnit) -> some View {
            Section {
                Text.shell("Opening balance")
                if hidden {
                    Text(HeroFigure.parts(for: .hidden(unit.currency), locale: locale))
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                } else {
                    Text(verbatim: Localizer(locale: locale).money(opening.amount))
                        .monospacedDigit()
                }
                if let date = displayDate(opening.date) {
                    Text(date, format: .dateTime.year().month().day())
                }
            }
        }

        /// The name of the title chip; hidden mode uses the neutral label of the unit.
        private func accountName(book: LedgerBook, unit: AccountUnit) -> String {
            (try? NativeAccountUnitLabel.text(
                for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Account")
        }

        private var title: String {
            guard hidden else { return Localizer(locale: locale)("Account") }
            guard let (book, unit) = resolved else { return Localizer(locale: locale)("Unavailable") }
            return
                (try? NativeAccountUnitLabel.text(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }

        private func displayDate(_ day: FinancialDate) -> Date? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
        }

        /// Builds the balance history and the data of its plot once for each key, off the main actor, and drops a
        /// stale result. A page that is too narrow for the history builds nothing.
        private func loadBalanceHistory(_ key: HistoryKey) async {
            guard key.isWide, let today = key.today, let (book, unit) = resolved else {
                balanceHistory = nil
                return
            }
            let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
            let locale = key.locale
            let task = Task.detached(priority: .userInitiated) { () -> NativeBalanceHistoryLoad in
                guard let history = try? NativeBalanceHistory.make(book: book, unit: reference, today: today) else {
                    return .unavailable
                }
                return .loaded(history, NativeBalanceHistoryPlot.make(history, locale: locale))
            }
            let result = await withTaskCancellationHandler {
                await task.value
            } onCancel: {
                task.cancel()
            }
            guard !Task.isCancelled, ledger.financialRead?.basis == key.basis else { return }
            balanceHistory = result
        }
    }
#endif
