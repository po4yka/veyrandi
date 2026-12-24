#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeJobForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        let session: NativeLifeSession
        let existing: NativeJob?
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.dismiss) var dismiss
        @State private var name = ""
        @State var currency: Currency?
        @State var error: String.LocalizationValue?

        private func draftValues() -> [AnyHashable] {
            [name, currency as AnyHashable]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: load,
                title: existing == nil ? "New job" : "Edit job", session: session, error: error,
                identifier: "native.life.job.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Job name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.life.job.name")
                if existing == nil {
                    NativeLifeCurrencyPicker(currency: $currency, fallback: currencySession?.value?.reportingCurrency)
                }
            }
        }

        private func load() {
            name = existing?.name ?? name
            currency =
                NativeLifeFormat.currencies(ledger.book, fallback: currencySession?.value?.reportingCurrency).first
        }

        func save() async {
            guard let valid = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            let saved = await session.update { book in
                if let existing, let index = book.jobs.firstIndex(where: { $0.id == existing.id }) {
                    book.jobs[index].name = valid
                } else {
                    guard let currency else { throw DomainValidationError.missingReference("currency") }
                    book.jobs.append(.init(name: valid, currency: currency, createdAt: ledger.now()))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    enum NativePayKind: String, CaseIterable, Identifiable {
        case hourly, fixed, piece
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .hourly: "Hourly"
            case .fixed: "Fixed period"
            case .piece: "Piece rate"
            }
        }
    }

    struct NativeJobTermsForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        let session: NativeLifeSession
        let job: NativeJob
        let existing: NativeJobTerms?
        @Environment(\.locale) var locale
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.dismiss) var dismiss
        @State private var kind = NativePayKind.hourly
        @State private var amount = ""
        @State private var unitName = ""
        @State private var starts: Date
        @State var overtime = ""
        @State private var deduction = ""
        @State private var referenceHours = ""
        @State var error: String.LocalizationValue?

        init(session: NativeLifeSession, job: NativeJob, existing: NativeJobTerms?, now: Date) {
            self.session = session
            self.job = job
            self.existing = existing
            _starts = State(initialValue: now)
        }

        private func draftValues() -> [AnyHashable] {
            [kind, amount, unitName, starts, overtime, deduction, referenceHours]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: fill,
                title: existing == nil ? "Add pay terms" : "Edit pay terms", session: session, error: error,
                identifier: "native.life.terms.save", save: save
            ) {
                LumenPicker(selection: $kind) {
                    ForEach(NativePayKind.allCases) { Text.shell($0.title).tag($0) }
                } label: {
                    Text.shell("Pay type")
                }
                .accessibilityIdentifier("native.life.terms.basis")
                NativeLifeAmountField(title: "Pay amount", text: $amount, identifier: "native.life.terms.amount")
                DatePicker(selection: $starts, displayedComponents: .date) { Text.shell("Starts") }
                    .accessibilityIdentifier("native.life.terms.starts")
                if kind == .piece {
                    TextField(text: $unitName) { Text.shell("Piece name").foregroundStyle(Lumen.secondaryInk) }
                        .accessibilityIdentifier("native.life.terms.unit")
                }
                if kind == .hourly {
                    TextField(text: $overtime) { Text.shell("Overtime multiplier").foregroundStyle(Lumen.secondaryInk) }
                        .fieldKeyboard(.decimalPad)
                        .accessibilityIdentifier("native.life.terms.overtime")
                } else {
                    TextField(text: $referenceHours) {
                        Text.shell(kind == .fixed ? "Hours in one period" : "Hours for one piece").foregroundStyle(
                            Lumen.secondaryInk)
                    }
                    .fieldKeyboard(.decimalPad)
                    .accessibilityIdentifier("native.life.terms.reference")
                }
                TextField(text: $deduction) {
                    Text.shell("Tax and deductions, percent").foregroundStyle(Lumen.secondaryInk)
                }
                .fieldKeyboard(.decimalPad)
                .accessibilityIdentifier("native.life.terms.deduction")
            }
        }

        func fill() {
            guard let existing else {
                starts = ledger.financialDay(referenceDate).flatMap(NativeFinancialDay.display) ?? starts
                return
            }
            starts = NativeFinancialDay.display(existing.starts) ?? starts
            let money: Money
            switch existing.definition.basis {
            case .hourly(let rate): kind = .hourly; money = rate
            case .fixed(let rate): kind = .fixed; money = rate
            case .piece(let rate, let name): kind = .piece; money = rate; unitName = name
            }
            amount = NativeLifeFormat.input(money, locale: locale)
            overtime = NativeLifeFormat.decimal(existing.definition.adjustments.overtimeMultiplier, locale: locale)
            let percent = NativeLifeFormat.scaled(existing.definition.adjustments.userDeductionRate, times: 100)
            deduction = percent.map { NativeLifeFormat.decimal($0, locale: locale) } ?? ""
            referenceHours = existing.referenceHours.map { NativeLifeFormat.decimal($0, locale: locale) } ?? ""
        }

        func definition() -> (PayDefinition, ExactDecimal?)? {
            guard let money = LocalizedMoneyInput.money(amount, currency: job.currency, locale: locale),
                money.isPositive
            else {
                error = "Enter an amount."
                return nil
            }
            guard let multiplier = NativeLifeFormat.parseDecimal(overtime, locale: locale, empty: .one),
                let percent = NativeLifeFormat.parseDecimal(deduction, locale: locale, empty: .zero),
                let rate = NativeLifeFormat.scaled(percent, over: 100),
                let adjustments = PayAdjustments.ifValid(
                    overtimeMultiplier: kind == .hourly ? multiplier : .one, userDeductionRate: rate)
            else {
                error = "Enter a deduction from 0 to 100 and an overtime multiplier of at least 1."
                return nil
            }
            let basis: PayBasis
            switch kind {
            case .hourly: basis = .hourly(money)
            case .fixed: basis = .fixed(money)
            case .piece:
                guard let name = NativeLifeFormat.name(unitName) else {
                    error = "Enter a name of up to 80 characters."
                    return nil
                }
                basis = .piece(money, unitName: name)
            }
            guard let hours = NativeLifeFormat.parseOptionalDecimal(referenceHours, locale: locale),
                hours?.isPositive ?? true,
                let made = PayDefinition.ifValid(basis: basis, adjustments: adjustments)
            else {
                error = "Enter hours of more than zero."
                return nil
            }
            return (made, kind == .hourly ? nil : hours)
        }

        func save() async {
            guard let (made, hours) = definition() else { return }
            guard let day = NativeFinancialDay.from(starts) else { return }
            let terms = NativeJobTerms(
                id: existing?.id ?? .init(), starts: day, definition: made, referenceHours: hours)
            var trial = job
            trial.terms.removeAll { $0.id == terms.id }
            trial.terms.append(terms)
            trial.terms.sort { $0.starts < $1.starts }
            guard NativeLifeBook.acceptsJobs([trial]) else {
                error = "Existing shifts do not fit these terms."
                return
            }
            let saved = await session.update { try $0.saveTerms(terms, jobID: job.id) }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }
#endif
