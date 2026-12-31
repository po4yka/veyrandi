#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAccountList<Lead: View, Supplementary: View>: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        private let lead: Lead
        private let supplementary: Supplementary
        private let past: FinancialDate?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell

        init(
            past: FinancialDate? = nil, @ViewBuilder lead: () -> Lead,
            @ViewBuilder supplementary: () -> Supplementary
        ) {
            self.past = past; self.lead = lead(); self.supplementary = supplementary()
        }

        var body: some View {
            let cutoff = past ?? ledger.financialDay(referenceDate)
            NativeRootColumns(identifier: "native.accounts") {
                NativeRootHeader()
                Group {
                    lead
                    Section {
                        if let book = ledger.book {
                            ForEach(NativeAccountOrderSheet.orderedUnits(book), id: \.id) { unit in
                                if past == nil {
                                    Button {
                                        shell.open(
                                            .accountUnit(
                                                root: .capital, spaceID: ledger.spaceID.rawValue,
                                                unitID: unit.id.rawValue))
                                    } label: {
                                        row(book, unit, cutoff: cutoff)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("native.account.\(unit.id.rawValue.uuidString)")
                                } else {
                                    row(book, unit, cutoff: cutoff)
                                        .accessibilityIdentifier("native.account.\(unit.id.rawValue.uuidString)")
                                }
                            }
                        }
                    } header: {
                        Text.shell("Accounts").foregroundStyle(Lumen.secondaryInk)
                    } footer: {
                        NativeBalanceDate(cutoff: cutoff)
                    }
                }
                .lumenListRows(true)
            } secondary: {
                supplementary.lumenListRows(true)
            }
        }

        private func row(_ book: LedgerBook, _ unit: AccountUnit, cutoff: FinancialDate?) -> some View {
            HStack {
                NativeAccountRow(book: book, unit: unit, cutoff: cutoff).lumenUnitPhase()
                Image(systemName: "chevron.forward")
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .opacity(past == nil ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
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
            .font(Font.allo(.body))
            .accessibilityElement(children: .combine)
        }

        private var identity: some View {
            VStack(alignment: .leading) {
                Text(verbatim: rowName)
                if !hidden {
                    Text(verbatim: unit.currency.code).font(Font.allo(.footnote)).foregroundStyle(
                        Color("ShellSecondaryLabel", bundle: .presentation))
                }
                if account?.inclusion.inTotals == false {
                    Text.shell("Not in totals").font(Font.allo(.footnote)).foregroundStyle(
                        Color("ShellSecondaryLabel", bundle: .presentation))
                }
            }
        }

        private var stacked: some View {
            VStack(alignment: .leading) {
                identity
                amount.fittedFigure()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var rowName: String {
            guard hidden else { return account?.name ?? unit.currency.code }
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }

        private var amount: some View {
            NativeAccountBalance(book: book, unit: unit, cutoff: cutoff)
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
#endif
