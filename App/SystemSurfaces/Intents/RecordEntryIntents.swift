import AppIntents
import Foundation
import Observation
import VeyrandiApplication

/// Holds validated record requests until a ledger is mounted. Amounts never travel in a URL. Each request is also
/// in a protected file until its draft is saved, so the end of the app before that does not lose it.
@MainActor
@Observable
final class NativeAutomationEntryInbox {
    static let shared = NativeAutomationEntryInbox(store: NativeAutomationEntryInbox.file)

    private(set) var pending: [NativeAutomationEntryRequest]
    @ObservationIgnored private let store: NativeAutomationRequestStore?

    init(store: NativeAutomationRequestStore?) {
        self.store = store
        pending = store?.pending() ?? []
    }

    func receive(_ request: NativeAutomationEntryRequest) {
        pending.append(request)
        try? store?.add(request)
    }

    /// Returns the requests of the mounted book. A request of another book waits for that book. A taken request stays
    /// in the file until `finished(_:)`.
    func take(spaceID: UUID) -> [NativeAutomationEntryRequest] {
        let taken = pending.filter { $0.spaceID == spaceID }
        pending.removeAll { $0.spaceID == spaceID }
        return taken
    }

    /// These requests have a saved draft, or the book refused them and the person was told, so they leave the file.
    func finished(_ requests: [NativeAutomationEntryRequest]) {
        try? store?.remove(requests)
    }

    private static var file: NativeAutomationRequestStore? {
        (try? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true))
            .map {
                NativeAutomationRequestStore(
                    url: $0.appendingPathComponent("Automation", isDirectory: true)
                        .appendingPathComponent("requests.json", isDirectory: false))
            }
    }
}

/// The shared path of the three Record actions. Nothing here writes a record: the host app saves a draft and the
/// person confirms it in the normal form.
enum RecordEntryHandoff {
    @MainActor
    // swiftlint:disable:next function_parameter_count
    static func submit(
        kind: NativeEntryKind, book: FinanceBookEntity, source: FinanceAccountEntity,
        destination: FinanceAccountEntity? = nil, category: FinanceCategoryEntity? = nil,
        amount: IntentCurrencyAmount, date: Date?, note: String?
    ) -> Outcome {
        guard let catalog = NativeAutomationCatalogStore.read(), catalog.spaceID == book.id else {
            return .done(unavailable)
        }
        let day = SystemSurfaceDisplay.financialDay(date ?? Date(), timeZone: .current) ?? catalog.day
        let request = NativeAutomationEntryRequest(
            spaceID: book.id, kind: kind, amountText: NSDecimalNumber(decimal: amount.amount).stringValue,
            currency: amount.currencyCode, date: day, sourceUnitID: source.id, destinationUnitID: destination?.id,
            categoryID: category?.id, note: note ?? "")
        do {
            try request.validate(in: catalog)
        } catch {
            let account = catalog.items.first { $0.kind == .account && $0.id == source.id.uuidString }
            if error.asksForAmount, let code = account?.currency {
                return .amountNeeded(
                    IntentDialog(LocalizedStringResource("Enter the amount in \(code).", table: "AppIntents")))
            }
            return .done(failure(error))
        }
        NativeAutomationEntryInbox.shared.receive(request)
        return .done(
            IntentDialog(LocalizedStringResource("Review it in Veyrandi. Not saved yet.", table: "AppIntents")))
    }

    /// The end of a Record action: a dialog, or a new request for the amount.
    enum Outcome {
        case done(IntentDialog)
        case amountNeeded(IntentDialog)

        /// A Shortcuts run can fill a required amount with a default in the device currency, so a wrong amount asks
        /// again instead of ending the action.
        func dialog(asking amount: IntentParameter<IntentCurrencyAmount>) throws -> IntentDialog {
            switch self {
            case .done(let dialog): dialog
            case .amountNeeded(let dialog): throw amount.needsValueError(dialog)
            }
        }
    }

    private static var unavailable: IntentDialog {
        IntentDialog(
            LocalizedStringResource(
                "Open this book in Veyrandi, then try again. The app lock closes this action.", table: "AppIntents"))
    }

    private static func failure(_ error: NativeAutomationEntryFailure) -> IntentDialog {
        switch error {
        case .bookChanged:
            unavailable
        case .missingAccount, .sameAccount:
            IntentDialog(LocalizedStringResource("Choose an available account.", table: "AppIntents"))
        case .missingCategory:
            IntentDialog(LocalizedStringResource("Choose an available category.", table: "AppIntents"))
        case .invalidAmount:
            IntentDialog(LocalizedStringResource("Enter a valid amount.", table: "AppIntents"))
        case .unsupportedCurrency, .currencyMismatch:
            IntentDialog(LocalizedStringResource("Use the currency of the account.", table: "AppIntents"))
        }
    }
}

struct RecordExpenseIntent: AppIntent {
    static let title = LocalizedStringResource("Record expense", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Opens an expense in Veyrandi for review. You save it there.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: LocalizedStringResource("Book", table: "AppIntents"))
    var book: FinanceBookEntity
    @Parameter(title: LocalizedStringResource("Account", table: "AppIntents"))
    var account: FinanceAccountEntity
    @Parameter(title: LocalizedStringResource("Amount", table: "AppIntents"))
    var amount: IntentCurrencyAmount
    @Parameter(title: LocalizedStringResource("Category", table: "AppIntents"))
    var category: FinanceCategoryEntity?
    @Parameter(title: LocalizedStringResource("Date", table: "AppIntents"), kind: .date)
    var date: Date?
    @Parameter(title: LocalizedStringResource("Note", table: "AppIntents"))
    var note: String?

    /// The Shortcuts sentence: the required values first, the optional ones under it.
    static var parameterSummary: some ParameterSummary {
        Summary("Record \(\.$amount) from \(\.$account) in \(\.$book)", table: "AppIntents") {
            \.$category
            \.$date
            \.$note
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(
            dialog: try RecordEntryHandoff.submit(
                kind: .expense, book: book, source: account, category: category, amount: amount, date: date,
                note: note
            ).dialog(asking: $amount))
    }
}

struct RecordIncomeIntent: AppIntent {
    static let title = LocalizedStringResource("Record income", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Opens income in Veyrandi for review. You save it there.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: LocalizedStringResource("Book", table: "AppIntents"))
    var book: FinanceBookEntity
    @Parameter(title: LocalizedStringResource("Account", table: "AppIntents"))
    var account: FinanceAccountEntity
    @Parameter(title: LocalizedStringResource("Amount", table: "AppIntents"))
    var amount: IntentCurrencyAmount
    @Parameter(title: LocalizedStringResource("Category", table: "AppIntents"))
    var category: FinanceCategoryEntity?
    @Parameter(title: LocalizedStringResource("Date", table: "AppIntents"), kind: .date)
    var date: Date?
    @Parameter(title: LocalizedStringResource("Note", table: "AppIntents"))
    var note: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Record \(\.$amount) to \(\.$account) in \(\.$book)", table: "AppIntents") {
            \.$category
            \.$date
            \.$note
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(
            dialog: try RecordEntryHandoff.submit(
                kind: .income, book: book, source: account, category: category, amount: amount, date: date,
                note: note
            ).dialog(asking: $amount))
    }
}

struct RecordTransferIntent: AppIntent {
    static let title = LocalizedStringResource("Record transfer", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Opens a transfer in Veyrandi for review. You save it there.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: LocalizedStringResource("Book", table: "AppIntents"))
    var book: FinanceBookEntity
    @Parameter(title: LocalizedStringResource("From", table: "AppIntents"))
    var source: FinanceAccountEntity
    @Parameter(title: LocalizedStringResource("To", table: "AppIntents"))
    var destination: FinanceAccountEntity
    @Parameter(title: LocalizedStringResource("Amount", table: "AppIntents"))
    var amount: IntentCurrencyAmount
    @Parameter(title: LocalizedStringResource("Date", table: "AppIntents"), kind: .date)
    var date: Date?
    @Parameter(title: LocalizedStringResource("Note", table: "AppIntents"))
    var note: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Move \(\.$amount) from \(\.$source) to \(\.$destination) in \(\.$book)", table: "AppIntents") {
            \.$date
            \.$note
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(
            dialog: try RecordEntryHandoff.submit(
                kind: .transfer, book: book, source: source, destination: destination, amount: amount, date: date,
                note: note
            ).dialog(asking: $amount))
    }
}
