import AppIntents
import Foundation
import Observation
import VeyrandiApplication
import VeyrandiPersistence

@MainActor
@Observable
final class NativeAutomationEntryInbox {
    static let shared = NativeAutomationEntryInbox(store: NativeAutomationEntryInbox.file)

    private(set) var pending: [NativeAutomationEntryRequest]
    @ObservationIgnored private var inFlight: Set<UUID> = []
    @ObservationIgnored private let store: (any NativeAutomationRequests)?

    init(store: (any NativeAutomationRequests)?) {
        self.store = store
        pending = store?.pending() ?? []
    }

    func receive(_ request: NativeAutomationEntryRequest) throws {
        guard let store else { throw CocoaError(.fileWriteUnknown) }
        try store.add(request)
        pending.append(request)
    }

    func take(spaceID: UUID) -> [NativeAutomationEntryRequest] {
        pending.filter { $0.spaceID == spaceID && inFlight.insert($0.id).inserted }
    }

    func finish(_ requests: [NativeAutomationEntryRequest], consumed: [NativeAutomationEntryRequest]) {
        defer { inFlight.subtract(requests.map(\.id)) }
        guard !consumed.isEmpty, let store else { return }
        do {
            try store.remove(consumed)
            let saved = Set(consumed.map(\.id))
            pending.removeAll { saved.contains($0.id) }
        } catch {
            NativeFailureLog.record("automation request remove", error)
        }
    }

    private static var file: NativeAutomationRequestStore? {
        do {
            let support = try FileManager.default.url(
                for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            return NativeAutomationRequestStore(
                url: support.appendingPathComponent("Automation", isDirectory: true)
                    .appendingPathComponent("requests.json", isDirectory: false))
        } catch {
            NativeFailureLog.record("automation request store location", error)
            return nil
        }
    }
}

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
        do {
            try NativeAutomationEntryInbox.shared.receive(request)
        } catch {
            NativeFailureLog.record("automation entry handoff", error)
            return .done(unavailable)
        }
        return .done(
            IntentDialog(LocalizedStringResource("Review it in Veyrandi. Not saved yet.", table: "AppIntents")))
    }

    enum Outcome {
        case done(IntentDialog)
        case amountNeeded(IntentDialog)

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
