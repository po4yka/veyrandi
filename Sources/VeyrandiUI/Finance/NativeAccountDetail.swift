#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAccountDetail: View {
        var exportScope = NativeRecordExportScope()
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let spaceID: UUID
        let unitID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeWindowWidth) private var windowWidth
        @State private var sheet: NativeAccountPageSheet?
        @State private var add: EntrySource?
        @State private var balanceHistory: NativeBalanceHistoryLoad?

        private var isWideEnoughForHistory: Bool { windowWidth >= NativeBalanceHistorySection.minimumWindowWidth }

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
                    if let source = correctionSource {
                        NativeAccountCorrectionForm(source: source, locale: locale, now: ledger.now())
                    }
                case .reconcile:
                    if let (_, unit) = resolved {
                        NativeAccountReconcileSheet(unit: unit, now: ledger.instant(referenceDate))
                    }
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

        private func detail(book: LedgerBook, unit: AccountUnit) -> some View {
            let cutoff = ledger.financialDay(referenceDate)
            let historyKey = HistoryKey(
                basis: ledger.financialRead?.basis, unit: unitID, today: cutoff, locale: locale,
                isWide: isWideEnoughForHistory)
            return List {
                Group {
                    NativeTitleChip(chip: .init(kind: .account, name: accountName(book: book, unit: unit)))
                    Section {
                        NativeAccountRow(book: book, unit: unit, cutoff: cutoff, showsName: false)
                            .accessibilityIdentifier("native.account.detail.balance")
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

        private func deficit(book: LedgerBook, unit: AccountUnit) -> Money? {
            guard let today = ledger.financialDay(referenceDate),
                let value = book.anchoredBalanceIfAvailable(
                    for: .init(spaceID: book.spaceID, id: unit.id), asOf: today),
                value.isNegative
            else { return nil }
            return value.negated()
        }

        private func statement(book: LedgerBook, unit: AccountUnit) -> NativePDFDocument? {
            guard !hidden, let request = exportScope.request, let today = ledger.financialDay(referenceDate),
                let opening = book.openings.first(where: {
                    $0.accountUnit.id == unit.id && $0.metadata.state.hasFinancialEffect
                }),
                today >= opening.date
            else { return nil }
            return .statement(
                unit.id, request: request, through: today, locale: locale)
        }

        private func openingSection(_ opening: AccountOpening, unit: AccountUnit) -> some View {
            Section {
                LabeledContent {
                    if hidden {
                        Text(HeroFigure.parts(for: .hidden(unit.currency), locale: locale))
                            .accessibilityLabel(Text.shell("Amounts are hidden"))
                    } else {
                        NativeFigureAmount(money: opening.amount, day: opening.date, meaning: .level)
                    }
                } label: {
                    Text.shell("Opening balance")
                    if let date = displayDate(opening.date) {
                        Text(date, format: .dateTime.year().month().day())
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.account.detail.opening")
            }
        }

        private func accountName(book: LedgerBook, unit: AccountUnit) -> String {
            (NativeAccountUnitLabel.textIfInBook(
                for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Account")
        }

        private var title: String {
            guard hidden else { return Localizer(locale: locale)("Account") }
            guard let (book, unit) = resolved else { return Localizer(locale: locale)("Unavailable") }
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }

        private func displayDate(_ day: FinancialDate) -> Date? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
        }

        private func loadBalanceHistory(_ key: HistoryKey) async {
            guard key.isWide, let today = key.today, let (book, unit) = resolved else {
                balanceHistory = nil
                return
            }
            let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
            let locale = key.locale
            let result = await offMainActor { () -> NativeBalanceHistoryLoad in
                guard let history = NativeBalanceHistory.makeIfAvailable(book: book, unit: reference, today: today)
                else {
                    return .unavailable
                }
                return .loaded(history, NativeBalanceHistoryPlot.make(history, locale: locale))
            }
            guard !Task.isCancelled, ledger.financialRead?.basis == key.basis else { return }
            balanceHistory = result
        }
    }
#endif
