#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeJobPage: View {
        let jobID: EntityID<Job>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var sheet: NativeJobSheet?
        @State private var retry: NativeLifeRetry?
        @State private var price = ""

        private var job: NativeJob? { life?.book?.jobs.first { $0.id == jobID } }
        private var saving: Bool { life?.isSaving ?? true }
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        var body: some View {
            LumenList {
                if let job, let today {
                    summarySection(job, today: today)
                    NativeJobMonthsSection(job: job, today: today)
                    termsSection(job)
                    shiftsSection(job)
                    receiptsSection(job)
                    hoursSection(job, today: today)
                    actionsSection(job)
                } else {
                    Text.shell("This record is no longer available.").lumenOpenRows()
                }
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(job?.name ?? "", hidden: hidden)))
            .accessibilityIdentifier("native.life.job")
            .sheet(item: $sheet) { kind in
                if let life, let job {
                    switch kind {
                    case .edit: NativeJobForm(session: life, existing: job)
                    case .terms(let terms):
                        NativeJobTermsForm(session: life, job: job, existing: terms, now: ledger.now())
                    case .shift(let shift): NativeShiftForm(session: life, job: job, existing: shift, now: ledger.now())
                    case .receipt: NativeJobReceiptPicker(session: life, job: job)
                    }
                }
            }
            .nativeLifeWriteFailure($retry, session: life)
        }

        private func summarySection(_ job: NativeJob, today: FinancialDate) -> some View {
            let summary = ledger.financialRead.flatMap {
                NativeWorkRecords.summaryIfAvailable(job, read: $0, cutoff: today)
            }
            return Section {
                NativeLifeMoneyRow(
                    title: "Net pay", value: summary?.net, identifier: "native.life.job.net", estimated: true)
                NativeLifeMoneyRow(
                    title: "Gross pay", value: summary?.gross, identifier: "native.life.job.gross", estimated: true)
                LabeledContent {
                    if let hours = summary?.paidHours {
                        Text.shell("\(NativeLifeFormat.hours(hours, locale: locale)) h").monospacedDigit()
                    } else {
                        Text.shell("Unavailable")
                    }
                } label: {
                    Text.shell("Paid hours")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.life.job.hours")
                NativeLifeMoneyRow(title: "Received", value: summary?.received, identifier: "native.life.job.received")
                if let missing = summary?.missingReceipts, missing > 0 {
                    Text.shell("A linked income record is no longer active.")
                        .accessibilityIdentifier("native.life.job.receipt.gap")
                }
            } footer: {
                Text.shell("An estimate is not income. Only linked records count as received.")
            }
        }

        private func termsSection(_ job: NativeJob) -> some View {
            Section {
                if job.terms.isEmpty {
                    Text.shell("Add pay terms to estimate pay.")
                }
                ForEach(job.terms.reversed()) { terms in
                    Button {
                        sheet = .terms(terms)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: NativeWorkText.pay(terms, hidden: hidden, locale: locale))
                            Text.shell("From \(NativePlanText.day(terms.starts, locale: locale))")
                                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                        .frame(minHeight: 44, alignment: .leading)
                    }
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("native.life.job.terms.row")
                }
                Button {
                    sheet = .terms(nil)
                } label: {
                    Text.shell("Add pay terms").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.job.terms.add").nativeWriteControl()
            } header: {
                Text.shell("Pay terms")
            }
        }

        private func shiftsSection(_ job: NativeJob) -> some View {
            Section {
                ForEach(job.activeShifts) { shift in
                    Button {
                        sheet = .shift(shift)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: NativeWorkText.span(shift.details, locale: locale))
                            if !shift.corrections.isEmpty {
                                Text.shell("Corrected").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            }
                        }
                        .frame(minHeight: 44, alignment: .leading)
                    }
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("native.life.job.shift.row")
                    .swipeActions {
                        Button(role: .destructive) {
                            Task {
                                retry = await life?.write {
                                    try $0.setShiftRemoved(shift.id, jobID: jobID, at: ledger.now())
                                }
                            }
                        } label: {
                            Text.shell("Remove")
                        }
                    }
                }
                Button {
                    sheet = .shift(nil)
                } label: {
                    Text.shell("Add shift").frame(minHeight: 44)
                }
                .disabled(job.terms.isEmpty)
                .accessibilityIdentifier("native.life.job.shift.add").nativeWriteControl()
            } header: {
                Text.shell("Shifts")
            }
        }

        private func receiptsSection(_ job: NativeJob) -> some View {
            Section {
                ForEach(job.receipts) { link in
                    Text(verbatim: receiptText(link))
                        .swipeActions {
                            Button(role: .destructive) {
                                Task {
                                    retry = await life?.write { try $0.unlinkReceipt(link.component, jobID: jobID) }
                                }
                            } label: {
                                Text.shell("Unlink")
                            }
                        }
                }
                Button {
                    sheet = .receipt
                } label: {
                    Text.shell("Link income record").frame(minHeight: 44)
                }
                .disabled(ledger.book == nil)
                .accessibilityIdentifier("native.life.job.receipt.add").nativeWriteControl()
            } header: {
                Text.shell("Income receipts")
            }
        }

        private func hoursSection(_ job: NativeJob, today: FinancialDate) -> some View {
            Section {
                NativeLifeAmountField(title: "Price", text: $price, identifier: "native.life.job.price")
                if let money = enteredPrice(job) { NativeWorkHoursRow(price: money, job: job, day: today) }
            } header: {
                Text.shell("Hours for a purchase")
            }
        }

        private func enteredPrice(_ job: NativeJob) -> Money? {
            guard let money = LocalizedMoneyInput.money(price, currency: job.currency, locale: locale) else {
                return nil
            }
            return money.isPositive ? money : nil
        }

        private func actionsSection(_ job: NativeJob) -> some View {
            Section {
                Button {
                    sheet = .edit
                } label: {
                    Text.shell("Edit job").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.job.edit").nativeWriteControl()
                Button {
                    Task {
                        retry = await life?.write { book in
                            guard let index = book.jobs.firstIndex(where: { $0.id == jobID }) else { return }
                            book.jobs[index].archived.toggle()
                        }
                    }
                } label: {
                    LumenWords(job.archived ? "Restore" : "Archive").frame(minHeight: 44)
                }
                .disabled(saving)
                .accessibilityIdentifier("native.life.job.archive").nativeWriteControl()
            }
        }
    }

    extension NativeJobPage {
        func receiptText(_ link: NativeLifeRecordLink) -> String {
            NativeWorkText.source(link, book: ledger.book, hidden: hidden, locale: locale, figures: figures)
        }
    }

    enum NativeJobSheet: Identifiable {
        case edit, receipt
        case terms(NativeJobTerms?)
        case shift(NativeShift?)

        var id: String {
            switch self {
            case .edit: "edit"
            case .receipt: "receipt"
            case .terms(let terms): "terms.\(terms?.id.rawValue.uuidString ?? "new")"
            case .shift(let shift): "shift.\(shift?.id.rawValue.uuidString ?? "new")"
            }
        }
    }

    struct NativeWorkHoursRow: View {
        let price: Money
        let job: NativeJob
        let day: FinancialDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            switch NativeWorkRecords.purchaseHoursIfAvailable(for: price, job: job, on: day) {
            case .hours(let hours, let net, _):
                VStack(alignment: .leading, spacing: 2) {
                    Text.shell("\("≈\u{00A0}" + NativeLifeFormat.hours(hours, locale: locale)) h")
                        .monospacedDigit()
                        .accessibilityIdentifier("native.life.hours.value")
                    if !hidden, let rate = NativeWorkText.rate(net, locale: locale) {
                        Text.shell("At \(rate) net pay an hour")
                            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .accessibilityElement(children: .combine)
            case .noReferenceHours:
                Text.shell("Add the hours of this pay type to its pay terms.")
            case .otherCurrency:
                Text.shell("This price is in another currency than the pay terms.")
            case .noNetPay:
                Text.shell("Net pay is zero on these pay terms.")
            case .noTerms, nil:
                Text.shell("Add pay terms to estimate pay.")
            }
        }
    }

    @MainActor
    enum NativeWorkText {
        static func pay(_ terms: NativeJobTerms, hidden: Bool, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            let money: Money
            let basis: String
            switch terms.definition.basis {
            case .hourly(let rate): money = rate; basis = localizer("Hourly")
            case .fixed(let rate): money = rate; basis = localizer("Fixed period")
            case .piece(let rate, let unit): money = rate; basis = localizer("Piece rate") + " \u{00B7} " + unit
            }
            return hidden ? basis : basis + " \u{00B7} " + localizer.money(money)
        }

        static func span(_ details: NativeShiftDetails, locale: Locale) -> String {
            let day = NativePlanText.day(details.day, locale: locale)
            let time = Date.FormatStyle(date: .omitted, time: .shortened).shown(in: locale)
            return day + ", " + details.startedAt.formatted(time) + "\u{2009}\u{2013}\u{2009}"
                + details.endedAt.formatted(time)
        }

        static func source(
            _ link: NativeLifeRecordLink, book: LedgerBook?, hidden: Bool, locale: Locale,
            figures: FigureRenderer? = nil
        ) -> String {
            guard let book, let event = book.events.first(where: { $0.id == link.event }),
                let component = event.components.first(where: { $0.id == link.component })
            else { return Localizer(locale: locale)("This record is no longer available.") }
            let day = event.dates.financialDate
            let meaning: NativeFigure.Meaning = component.purpose == .income ? .income : .cost
            let amount =
                figures?.text(component.amount, on: day, as: meaning, estimated: false)?.shown
                ?? Localizer(locale: locale).money(component.amount)
            let title =
                hidden
                ? NativeSourceRecords.payee(of: event, in: book).map(NativeNameMask.masked) ?? ""
                : NativeSourceRecords.title(of: event, in: book)
            let parts = [
                NativePlanText.day(day, locale: locale), title,
                hidden ? "" : amount,
            ]
            return parts.filter { !$0.isEmpty }.joined(separator: " \u{00B7} ")
        }

        static func rate(_ net: ExactQuantity, locale: Locale) -> String? {
            guard case .money(let currency) = net.unit,
                let money = MoneyCalculations.moneyIfRepresentable(net, using: currency.quantization)
            else { return nil }
            return Localizer(locale: locale).money(money)
        }
    }
#endif
