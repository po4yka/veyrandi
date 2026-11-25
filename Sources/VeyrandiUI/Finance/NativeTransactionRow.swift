#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A record that is saved on this device and waits for the shared book to confirm it.
    struct NativeSyncMarker: View {
        var body: some View {
            Label {
                Text.shell("Waiting to sync")
            } icon: {
                Image(systemName: "icloud.and.arrow.up")
            }
            .font(.caption)
            .foregroundStyle(Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
            .accessibilityIdentifier("native.transaction.waitingToSync")
        }
    }

    struct NativeTransactionRow: View {
        let event: LedgerEvent
        var markForm = NativeEntityMark.Form.tile
        /// False in a list with a day header above each group of rows.
        var showsDate = true
        /// False on the page of the account that the row belongs to.
        var showsAccount = true
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?

        var body: some View {
            HStack(alignment: .top, spacing: 12) {
                if let book = ledger?.book { NativeEntityMark(identity: .record(event, in: book), form: markForm) }
                content.frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
        }

        private var content: some View {
            Group {
                if verticalSizeClass == .compact {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            rowContent
                        }
                        .labeledContentStyle(NativeTransactionInlineLabelStyle())
                        .fixedSize(horizontal: true, vertical: false)
                        stackedContent
                    }
                } else {
                    stackedContent
                }
            }
        }

        private var stackedContent: some View {
            VStack(alignment: .leading, spacing: 6) { rowContent }
                .labeledContentStyle(NativeTransactionLabeledContentStyle())
        }

        @ViewBuilder private var rowContent: some View {
            if ledger?.waitingToSync.contains(event.id) == true { NativeSyncMarker() }
            let names =
                hidden
                ? NativeTransactionRowNames() : NativeTransactionRowNames(event: event, book: ledger?.book)
            if event.components.count == 1, let component = event.components.first {
                LabeledContent {
                    amount(component)
                } label: {
                    if let title = names.title { Text(verbatim: title) } else { purposeTitle(component) }
                }
            } else {
                if let title = names.title { Text(verbatim: title) }
                ForEach(event.components, id: \.id) { component in
                    LabeledContent {
                        amount(component)
                    } label: {
                        purposeTitle(component)
                    }
                }
            }
            if let detail = detail(names) {
                Text(verbatim: detail).font(.caption).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func purposeTitle(_ component: EventComponent) -> Text {
            Text.shell(LocalizedStringKey(hidden ? "Record" : component.purpose.nativeTitle))
        }

        /// The category and the account, then the date when no day header above the row states it.
        private func detail(_ names: NativeTransactionRowNames) -> String? {
            var parts = showsAccount ? names.details : names.details.filter { $0 != names.account }
            if showsDate, let date = NativeFinancialDay.display(event.dates.financialDate) {
                parts.append(date.formatted(.dateTime.year().month().day().locale(locale)))
            }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }

        @ViewBuilder private func amount(_ component: EventComponent) -> some View {
            if hidden {
                Text(HeroFigure.parts(for: .hidden(component.amount.currency), locale: locale))
                    .accessibilityLabel(Text.shell("Amounts are hidden"))
            } else {
                let shown = signed(component)
                Text(verbatim: Localizer(locale: locale).money(shown.value, signed: shown.signed))
                    .monospacedDigit()
                    .foregroundStyle(
                        component.purpose == .income ? Color("OverviewPositive", bundle: .module) : Color.primary)
            }
        }

        /// DESIGN.md section 6: an expense shows a minus sign; income, a refund, and a deposit return show a plus
        /// sign; another record takes the sign of its one account movement. A component with more movements, such
        /// as a transfer, has no direction in a list.
        private func signed(_ component: EventComponent) -> (value: Money, signed: Bool) {
            let outflow = (try? component.amount.negated()) ?? component.amount
            switch component.purpose {
            case .expense, .fee: return (outflow, true)
            case .income, .refund, .depositReturn: return (component.amount, true)
            default:
                let own = event.movements.filter { $0.component.id == component.id }
                // A retained deposit has one movement of zero: no money moves, so it has no direction.
                guard own.count == 1, !own[0].amount.isZero else { return (component.amount, false) }
                return (own[0].amount.isNegative ? outflow : component.amount, true)
            }
        }
    }

    /// The names that a record row shows: its note, payee, category, and account, resolved in its book.
    struct NativeTransactionRowNames {
        private(set) var title: String?
        private(set) var account: String?
        private(set) var details: [String] = []

        init() {}

        init(event: LedgerEvent, book: LedgerBook?) {
            guard let book else { return }
            let catalog = book.catalog
            let note = event.content.note?.trimmingCharacters(in: .whitespacesAndNewlines)
            let payee = event.components.lazy.compactMap(\.counterparty).compactMap { reference in
                catalog.counterparties.first { $0.id == reference.id }?.name
            }.first
            let category = Self.distinct(
                event.content.classifications.compactMap { split in
                    split.category.flatMap { reference in catalog.categories.first { $0.id == reference.id }?.name }
                }
            ).joined(separator: ", ")
            let account = Self.distinct(
                event.movements.compactMap { movement in
                    book.units.first { $0.id == movement.accountUnit.id }.flatMap { unit in
                        book.accounts.first { $0.id == unit.account.id }?.name
                    }
                }
            ).joined(separator: ", ")
            title = [note, payee, category].compactMap { $0 }.first { !$0.isEmpty }
            self.account = account.isEmpty ? nil : account
            details = [category, account].filter { !$0.isEmpty && $0 != title }
        }

        private static func distinct(_ values: [String]) -> [String] {
            var seen = Set<String>()
            return values.filter { seen.insert($0).inserted }
        }
    }

    private struct NativeTransactionInlineLabelStyle: LabeledContentStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                configuration.label.fixedSize(horizontal: true, vertical: false)
                configuration.content.fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private struct NativeTransactionLabeledContentStyle: LabeledContentStyle {
        @Environment(\.dynamicTypeSize) private var textSize

        func makeBody(configuration: Configuration) -> some View {
            if textSize.isAccessibilitySize {
                stacked(configuration)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        configuration.label.fixedSize(horizontal: true, vertical: true)
                        Spacer(minLength: 8)
                        configuration.content
                            .fixedSize(horizontal: true, vertical: true)
                    }
                    stacked(configuration)
                }
            }
        }

        private func stacked(_ configuration: Configuration) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                configuration.label
                ViewThatFits(in: .horizontal) {
                    configuration.content.fixedSize(horizontal: true, vertical: true)
                    ScrollView(.horizontal) {
                        configuration.content.fixedSize(horizontal: true, vertical: true)
                    }
                    .scrollIndicators(.visible)
                    // A scroll view is its own accessibility container, so the row's combine would drop the amount.
                    .accessibilityRepresentation { configuration.content }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    extension ComponentPurpose {
        var nativeTitle: String {
            switch self {
            case .expense: "Expense"
            case .income: "Income"
            case .transferPrincipal: "Transfer"
            case .fee: "Fee"
            case .refund: "Refund"
            case .interest: "Interest"
            case .reconciliation: "Reconciliation"
            case .assetPrincipal: "Asset principal"
            case .debtPrincipal: "Debt principal"
            case .depositExposure: "Deposit"
            case .depositReturn: "Deposit return"
            case .retainedDeposit: "Retained deposit"
            }
        }
    }
#endif
