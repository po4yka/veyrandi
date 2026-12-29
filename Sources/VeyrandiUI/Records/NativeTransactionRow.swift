#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSyncMarker: View {
        var body: some View {
            Label {
                Text.shell("Waiting to sync")
            } icon: {
                Image(systemName: "icloud.and.arrow.up")
            }
            .font(Font.allo(.footnote))
            .foregroundStyle(Color("ShellSecondaryLabel", bundle: Bundle.presentation))
            .accessibilityIdentifier("native.transaction.waitingToSync")
        }
    }

    struct NativeTransactionRow: View {
        let event: LedgerEvent
        var markForm = NativeEntityMark.Form.row
        var showsDate = true
        var showsAccount = true
        var showsCategory = true
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?

        var body: some View {
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                if showsCategory, let book = ledger?.book {
                    NativeEntityMark(identity: .record(event, in: book), form: markForm)
                }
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
            if ledger?.isWaitingToSync(event.id) == true { NativeSyncMarker() }
            let names = NativeTransactionRowNames(
                event: event, book: ledger?.book, hidden: hidden, localizer: Localizer(locale: locale),
                showsCategory: showsCategory)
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
                Text(verbatim: detail.shown).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityLabel(Text(verbatim: detail.spoken))
            }
        }

        private func purposeTitle(_ component: EventComponent) -> Text {
            Text.shell(LocalizedStringKey(hidden ? "Record" : component.purpose.nativeTitle))
        }

        private func detail(_ names: NativeTransactionRowNames) -> (shown: String, spoken: String)? {
            var parts = showsAccount ? names.details : names.details.filter { $0 != names.account }
            if names.title != nil, event.components.contains(where: { $0.purpose == .refund }) {
                parts.insert(Localizer(locale: locale)("Refund"), at: 0)
            }
            if showsDate, let date = NativeFinancialDay.display(event.dates.financialDate) {
                parts.append(date.formatted(.dateTime.year().month().day().shown(in: locale)))
            }
            guard !parts.isEmpty else { return nil }
            let spoken = parts.map { $0 == names.account ? names.spokenAccount ?? $0 : $0 }
            return (parts.joined(separator: " · "), spoken.joined(separator: " · "))
        }

        private var amountFont: Font? {
            markForm == .lead ? Lumen.figureFont(22, weight: .semibold, relativeTo: .title2) : nil
        }

        @ViewBuilder private func amount(_ component: EventComponent) -> some View {
            if hidden {
                Text(HeroFigure.parts(for: .hidden(component.amount.currency), locale: locale)).font(amountFont)
                    .accessibilityLabel(Text.shell("Amounts are hidden"))
            } else {
                let shown = signed(component)
                let time = lifeText(component)
                let money = Localizer(locale: locale).money(shown.value, signed: shown.signed)
                Text(verbatim: time?.shown ?? money)
                    .font(amountFont)
                    .accessibilityLabel(Text(verbatim: time?.spoken ?? money))
                    .monospacedDigit()
                    .foregroundStyle(
                        component.purpose == .income ? Color("OverviewPositive", bundle: .presentation) : Color.primary)
            }
        }

        private func lifeText(_ component: EventComponent) -> (shown: String, spoken: String)? {
            guard figures.showsTime else { return nil }
            do {
                return try Self.entry(component, in: event, refunds: ledger?.lifeTimeRefunds).flatMap {
                    figures.text($0)
                }
            } catch {
                NativeFailureLog.record("transaction row time", error)
                return nil
            }
        }

        static func entry(
            _ component: EventComponent, in event: LedgerEvent, refunds: NativeLifeTimeRefunds?
        ) throws -> FigureEntry? {
            let shown = signed(component, in: event).value
            let flow = try ReportFlow.kind(component: component, movements: event.movements)
            let date = event.dates.financialDate
            if flow.refund {
                guard let refunds else { return nil }
                return FigureEntry(
                    NativeFigure(.refund(component, date, refunds), as: .change), money: ExactRational(shown.amount),
                    estimated: false)
            }
            guard flow.income || flow.expense else { return nil }
            return FigureEntry(shown, on: date, as: flow.expense ? .cost : .income, estimated: false)
        }

        private func signed(_ component: EventComponent) -> (value: Money, signed: Bool) {
            Self.signed(component, in: event)
        }

        private static func signed(_ component: EventComponent, in event: LedgerEvent) -> (value: Money, signed: Bool) {
            let outflow = component.amount.negated()
            switch component.purpose {
            case .expense, .fee: return (outflow, true)
            case .income, .refund, .depositReturn: return (component.amount, true)
            default:
                let own = event.movements.filter { $0.component.id == component.id }
                guard own.count == 1, !own[0].amount.isZero else { return (component.amount, false) }
                return (own[0].amount.isNegative ? outflow : component.amount, true)
            }
        }
    }

    struct NativeTransactionRowNames {
        private(set) var title: String?
        private(set) var account: String?
        private(set) var spokenAccount: String?
        private(set) var details: [String] = []

        init(event: LedgerEvent, book: LedgerBook?, hidden: Bool, localizer: Localizer, showsCategory: Bool = true) {
            guard let book else { return }
            let catalog = book.catalog
            let note = hidden ? nil : event.content.note?.trimmingCharacters(in: .whitespacesAndNewlines)
            let payee = event.components.lazy.compactMap(\.counterparty).compactMap { reference in
                catalog.counterparties.first { $0.id == reference.id }?.name
            }.first
            let category = Self.distinct(
                event.content.classifications.compactMap { split in
                    split.category.flatMap { reference in catalog.categories.first { $0.id == reference.id }?.name }
                }
            ).joined(separator: " + ")
            let outgoing =
                event.movements.contains { $0.amount.isNegative }
                && event.movements.contains { !$0.amount.isNegative && !$0.amount.isZero }
            let ordered =
                outgoing ? event.movements.sorted { $0.amount.isNegative && !$1.amount.isNegative } : event.movements
            let accounts = Self.distinct(
                ordered.compactMap { movement in
                    book.units.first { $0.id == movement.accountUnit.id }.flatMap { unit in
                        book.accounts.first { $0.id == unit.account.id }?.name
                    }
                }
            )
            let locale = localizer.locale
            let account = outgoing ? accounts.joinedByArrow(in: locale) : accounts.listed(in: locale)
            if outgoing, accounts.count > 1 {
                let spoken = accounts.prefix(1) + accounts.dropFirst().map { localizer("Transfer to \($0)") }
                spokenAccount = NativeNameMask.name(spoken.listed(in: locale), hidden: hidden)
            }
            let place = event.content.annotations.place.flatMap { reference in
                catalog.places.first { $0.id == reference.id }?.name
            }
            let known = showsCategory ? category : ""
            let shown = [note, payee, showsCategory ? nil : place, showsCategory || !hidden ? category : account]
                .compactMap(\.self).first { !$0.isEmpty }
            title = shown.map { NativeNameMask.name($0, hidden: hidden) }
            self.account = account.isEmpty ? nil : NativeNameMask.name(account, hidden: hidden)
            details = [payee ?? "", known, account].filter { !$0.isEmpty && $0 != shown }.map {
                NativeNameMask.name($0, hidden: hidden)
            }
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

    struct NativeTransactionLabeledContentStyle: LabeledContentStyle {
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var titleWidth = 110

        func makeBody(configuration: Configuration) -> some View {
            if textSize.isAccessibilitySize {
                stacked(configuration)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        configuration.label
                            .frame(
                                minWidth: titleWidth, idealWidth: titleWidth, maxWidth: .infinity, alignment: .leading)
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
                configuration.content.fittedFigure()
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
            case .debtPrincipal: "Debt"
            case .depositExposure: "Deposit"
            case .depositReturn: "Deposit return"
            case .retainedDeposit: "Retained deposit"
            }
        }
    }
#endif
