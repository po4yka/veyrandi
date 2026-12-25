import Foundation
import Observation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension AccountType {
    var titleKey: String { self == .deposit ? "label.account.deposit" : rawValue.capitalized }
}

@MainActor
@Observable
final class NativeAccountDraft {
    private struct Attempt {
        let command: LedgerCommand
        let basis: CalculationReadBasis
        let instant: Date
        let name: String
        let opening: Money
    }

    private(set) var currency: Currency? { didSet { if currency != oldValue { pending = nil } } }
    var name = "" { didSet { if name != oldValue { pending = nil } } }
    var opening = "" { didSet { if opening != oldValue { pending = nil } } }
    var date: Date { didSet { if date != oldValue { pending = nil } } }
    var type: AccountType? { didSet { if type != oldValue { pending = nil } } }
    private(set) var isSaving = false
    @ObservationIgnored private var identity = NativeAccountSetup()
    @ObservationIgnored private var pending: Attempt?
    @ObservationIgnored private var last: Attempt?

    init(now: Date, type: AccountType? = nil) {
        date = now
        self.type = type
    }

    var accountID: EntityID<Account> { identity.accountID }
    var saved: (name: String, opening: Money)? { last.map { ($0.name, $0.opening) } }

    var code: String? { currency?.code }
    var curve: WeaveCurve { type.flatMap { WeaveCurve(rawValue: $0.rawValue) } ?? .bank }
    var isNamed: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    func choose(_ currency: Currency?) { self.currency = currency }

    func choose(_ type: AccountType, named suggestion: String, replacing suggestions: [String]) {
        if name.isEmpty || suggestions.contains(name) { name = suggestion }
        self.type = type
    }

    func balance(_ locale: Locale) -> Money? {
        guard let currency else { return nil }
        let typed = opening.trimmingCharacters(in: .whitespacesAndNewlines)
        return LocalizedMoneyInput.money(typed.isEmpty ? "0" : typed, currency: currency, locale: locale)
    }

    func blocked(_ locale: Locale) -> LocalizedStringKey? {
        if !isNamed { return "Enter an account name." }
        return balance(locale) == nil ? "Enter the balance." : nil
    }

    func save(in ledger: NativeLedgerSession, locale: Locale) async -> Bool {
        guard blocked(locale) == nil, !isSaving, !ledger.isSaving, ledger.failure != .unknownOutcome else {
            return false
        }
        isSaving = true
        defer { isSaving = false }
        if pending == nil, let last {
            switch await ledger.releaseUnsaved(last.command, expectedBasis: last.basis) {
            case .saved: return true
            case .blocked: return false
            case .discarded:
                identity = NativeAccountSetup()
                self.last = nil
            }
        }
        guard let attempt = pending ?? attempt(in: ledger, locale: locale) else { return false }
        pending = attempt
        last = attempt
        if await ledger.commit(attempt.command, expectedBasis: attempt.basis, at: attempt.instant) { return true }
        if ledger.failure != .unknownOutcome { pending = nil }
        return false
    }

    func release(in ledger: NativeLedgerSession) async {
        guard let last, ledger.failure != .unknownOutcome else { return }
        await ledger.releaseUnsaved(last.command, expectedBasis: last.basis)
    }

    private func attempt(in ledger: NativeLedgerSession, locale: Locale) -> Attempt? {
        guard let type, let opening = balance(locale), let basis = ledger.financialRead?.basis,
            let day = NativeFinancialDay.from(date)
        else { return nil }
        let instant = ledger.instant(nil)
        let command = identity.commandIfAvailable(
            .init(
                name: name, type: type, opening: opening, date: day, starter: starter(in: ledger, locale: locale)),
            spaceID: ledger.spaceID, deviceID: ledger.deviceID, instant: instant)
        return command.map { Attempt(command: $0, basis: basis, instant: instant, name: name, opening: opening) }
    }

    private func starter(in ledger: NativeLedgerSession, locale: Locale) -> [NativeStarterCategory: String] {
        guard ledger.book?.catalog.categories.isEmpty == true else { return [:] }
        let text = Localizer(locale: locale)
        return [
            .groceries: text("Groceries"), .eating: text("Eating out"), .transport: text("Transport"),
            .housing: text("Housing"), .health: text("Health"), .subscriptions: text("Subscriptions"),
            .salary: text("Salary"),
        ]
    }
}

#if os(iOS)
    struct NativeSetupFailure: View {
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let failure = ledger.failure {
                switch failure {
                case .unknownOutcome: Text.shell("The save outcome is unknown. Check the original operation.")
                case .conflict: Text.shell("The saved data changed. Review the current account before retrying.")
                case .open, .save: Text.shell("Setup was not saved. Your entries remain available.")
                }
                Button {
                    Task { await ledger.load() }
                } label: {
                    Text.shell("Check original operation")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.setup.lookup")
            }
        }
    }
#endif
