import Observation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCapitalSheet: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    let edit: MacCapitalEdit
    let selection: MacCapitalSelection
    let active: Bool
    @Binding var locked: Bool
    @Binding var mask: Bool
    private var covered: Bool { locked }
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        ZStack {
            Lumen.page
            if let session = ledger.session, session.spaceID == edit.source.ledger.spaceID {
                MacCapitalEditor(
                    review: MacCapitalReview(edit: edit, ledger: ledger, session: session) { saved in
                        selection.saved = saved
                        selection.edit = nil
                    }
                )
                .disabled(covered || hidden)
                .opacity(covered || hidden ? 0 : 1)
                .accessibilityHidden(covered || hidden)
            }
            if covered {
                VStack {
                    Label("Veyrandi", systemImage: "eye.slash")
                    if active && locked {
                        Button("Show book") {
                            Task {
                                if await MacOwnerCheck.passes("show the book", in: locale) { locked = false }
                            }
                        }
                    }
                }
            } else if hidden {
                Button("Show amounts", systemImage: "eye") { mask = false }
            }
        }
        .frame(minWidth: 425, idealWidth: 510, minHeight: 400, idealHeight: 590)
        .interactiveDismissDisabled()
    }
}

@MainActor @Observable
final class MacCapitalReview {
    let edit: MacCapitalEdit
    let ledger: MacLedger
    let session: NativeLedgerSession
    private let finish: (Bool) -> Void
    private(set) var submission: NativeCorrectionSubmission?
    private(set) var working = false
    var invalid = false
    var issue: Text?
    var ready: Bool { submission != nil }
    var stale: Bool { ledger.read?.basis != edit.source.basis || session !== ledger.session }

    init(
        edit: MacCapitalEdit, ledger: MacLedger, session: NativeLedgerSession, finish: @escaping (Bool) -> Void
    ) {
        self.edit = edit
        self.ledger = ledger
        self.session = session
        self.finish = finish
    }

    func prepare(at now: Date = Date(), _ make: (UUID, Date) throws -> LedgerCommand) {
        guard !working, !ready, !stale, ledger.canSave else { return }
        issue = nil
        do {
            let command = try make(session.deviceID, now)
            let model = NativeCorrectionSubmission(ledger: session)
            invalid = false
            working = true
            submission = model
            Task {
                defer { working = false }
                guard !stale, ledger.canSave else {
                    submission = nil
                    invalid = true
                    issue =
                        stale ? Text("The book changed. Reopen the editor.") : Text("The change could not be saved.")
                    return
                }
                await ledger.changeRecords {
                    _ = await model.prepare(command, source: edit.source, at: now)
                    return false
                }
            }
        } catch {
            invalid = true
            issue = MacFormIssue.failure(error)
        }
    }

    func refuse(_ reason: Text?) {
        issue = reason
        invalid = reason != nil
    }

    func save() {
        guard let submission, !working, ledger.canSave, session === ledger.session,
            !stale || submission.failure == .unknownOutcome
        else { return }
        working = true
        Task {
            defer { working = false }
            guard ledger.canSave, ledger.session === session else { return }
            await ledger.changeRecords {
                if !submission.isRetained, await !submission.retryRetention() { return false }
                await submission.submit(at: Date())
                return submission.saved
            }
            if submission.saved { finish(true) }
        }
    }

    func abandon(close: Bool) {
        guard !working else { return }
        guard let submission else { finish(false); return }
        working = true
        Task {
            defer { working = false }
            guard ledger.session === session, !ledger.changingBook else { return }
            var released = false
            await ledger.changeRecords {
                released = await submission.reviewAgain()
                return submission.saved
            }
            if submission.saved { finish(true); return }
            if released {
                self.submission = nil
                if close { finish(false) }
            }
        }
    }

    func recoverIfNeeded() {
        guard ledger.session === session, let submission, !submission.saved,
            submission.isRetained || submission.failure == .unknownOutcome,
            let pending = submission.pending
        else { return }
        ledger.entrySession?.recover(pending.operationID, in: session)
    }
}

private struct MacCapitalEditor: View {
    @State var review: MacCapitalReview

    var body: some View {
        form.onDisappear { review.recoverIfNeeded() }
    }

    @ViewBuilder private var form: some View {
        switch review.edit.action {
        case .account(let account, let opening):
            MacAccountCorrection(review: review, account: account, opening: opening)
        case .debt(let original):
            MacDebtForm(review: review, original: original)
        case .change(let plan, let action):
            MacDebtChange(review: review, plan: plan, action: action)
        case .payoff(let plan):
            MacDebtPayoff(review: review, plan: plan)
        case .repayment(let plan):
            MacDebtPayment(review: review, plan: plan)
        case .trade(let asset, let plan, let side):
            MacTradeForm(review: review, asset: asset, source: plan, side: side)
        case .reverse(let asset, let plan, let trade):
            MacReverseTrade(review: review, asset: asset, source: plan, trade: trade)
        case .investment, .metadata, .price:
            MacInvestmentForm(review: review)
        case .noncash(let source, let correction):
            MacNoncashForm(review: review, source: source, correction: correction)
        case .archive(let item):
            MacNoncashArchive(review: review, item: item)
        }
    }
}

struct MacCapitalForm<Fields: View>: View {
    let review: MacCapitalReview
    var complete = true
    let prepare: () -> Void
    @ViewBuilder let fields: Fields

    var body: some View {
        VStack(spacing: 12) {
            Form {
                fields
            }.formStyle(.grouped).scrollContentBackground(.hidden)
            if review.submission?.failure == .unknownOutcome {
                Text("Could not confirm the save. Check the book and try again.")
            } else if review.stale {
                Text("The book changed. Reopen the editor.")
            } else if review.submission?.failure != nil {
                Text("Could not save. Check the book and try again.")
            } else if review.invalid {
                review.issue ?? Text("The values could not be prepared. Reopen the editor and try again.")
            }
            HStack {
                Button("Cancel") { review.abandon(close: true) }
                    .keyboardShortcut(.cancelAction)
                    .disabled(review.submission?.canClose == false)
                Spacer()
                if let submission = review.submission {
                    Button("Edit") { review.abandon(close: false) }
                        .disabled(!submission.canClose || review.stale)
                    Button(submission.failure == nil ? LocalizedStringKey("Save") : "Retry") {
                        review.save()
                    }
                    .macPrimaryAction().keyboardShortcut(.defaultAction)
                    .disabled(!review.ledger.canSave || (review.stale && submission.failure != .unknownOutcome))
                } else {
                    Button("Review changes", action: prepare)
                        .macPrimaryAction().keyboardShortcut(.defaultAction)
                        .disabled(!complete || review.stale || !review.ledger.canSave)
                }
            }.padding(.horizontal)
        }
        .padding(.bottom)
        .disabled(review.working || review.ledger.changingBook)
    }
}

struct MacCapitalCurrency: View {
    @Binding var currency: Currency?

    var body: some View {
        Picker("Currency", selection: $currency) {
            Text("Choose").tag(Currency?.none)
            ForEach(Currency.supportedCodes, id: \.self) { code in
                Text(verbatim: code).tag(Currency(isoCode: code))
            }
        }
    }
}

extension FinancialDate {
    var macDate: Date? {
        Calendar(identifier: .gregorian).date(from: .init(year: year, month: month, day: day, hour: 12))
    }
}

extension MacCapitalReview {
    func prepare(checking found: Text?, _ make: (UUID, Date) throws -> LedgerCommand) {
        guard let found else { prepare(make); return }
        invalid = true
        issue = found
    }
}

enum MacCapitalIssue {
    static func number(
        _ text: String, in field: Text, places: Int = 128, locale: Locale, optional: Bool = false
    ) -> Text? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if optional && value.isEmpty { return nil }
        if parsed(value, places: places, locale: locale) != nil { return nil }
        if places < 128, parsed(value, places: 128, locale: locale) != nil {
            return places == 0
                ? Text("Enter a whole number in \(field).") : Text("Use up to \(places) decimal places in \(field).")
        }
        return Text("Enter a number in \(field).")
    }

    static func days(_ text: String, in field: Text) -> Text? {
        guard let days = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)),
            NoncashDefinition.freshnessRange.contains(days)
        else {
            return Text("Enter a whole number in \(field).")
        }
        return nil
    }

    static func percent(_ text: String, in field: Text, places: Int = 128, locale: Locale) -> Text? {
        if let found = number(text, in: field, places: places, locale: locale) { return found }
        let value = parsed(text.trimmingCharacters(in: .whitespacesAndNewlines), places: places, locale: locale)
        guard let value, value.isPositive, value <= ExactDecimal(integer: 100) else {
            return Text("Enter a percent above 0 and up to 100 in \(field).")
        }
        return nil
    }

    private static func parsed(_ text: String, places: Int, locale: Locale) -> ExactDecimal? {
        do {
            return try NativeLocalizedDecimalInput.parse(
                text, maximumFractionDigits: places, localeIdentifier: locale.identifier)
        } catch { return nil }
    }

    static func future(_ date: Date, cutoff: FinancialDate) -> Text? {
        guard let day = MacFinancialDateText.localDay(date), day > cutoff else { return nil }
        return Text("The date is in the future.")
    }

    static func currency(_ currency: Currency?) -> Text? {
        currency == nil ? Text("Choose a currency in Currency.") : nil
    }
}
