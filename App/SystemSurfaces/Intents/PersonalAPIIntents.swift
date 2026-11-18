import AppIntents
import Foundation
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// The Personal data API (F-094): Shortcuts actions that a personal tool calls with a token from Settings ›
/// Connections › Personal data API. The token names its rights and its expiry; a revoked or expired token reads and
/// changes nothing. There is no network endpoint: the actions run on this device only.
enum NativePersonalAPILocation {
    static var store: NativePersonalAPIStore? { NativePersonalAPIStore.standard }

    static func dialog(_ error: any Error) -> IntentDialog {
        switch error as? NativePersonalAPIError {
        case .expired: IntentDialog(LocalizedStringResource("This token has expired.", table: "AppIntents"))
        case .revoked: IntentDialog(LocalizedStringResource("This token was revoked.", table: "AppIntents"))
        case .scope: IntentDialog(LocalizedStringResource("This token cannot add records.", table: "AppIntents"))
        default: IntentDialog(LocalizedStringResource("This token is not valid.", table: "AppIntents"))
        }
    }

    /// While the app lock is on, no action returns records outside the app: a token or the device passcode does
    /// not stand in for the lock of the app (F-094).
    @MainActor static var appLocked: Bool { NativeLockComposition.storedAuthenticationEnabled(namespace: nil) }

    static var lockedDialog: IntentDialog {
        IntentDialog(
            LocalizedStringResource(
                "Open this book in Veyrandi, then try again. The app lock closes this action.", table: "AppIntents"))
    }
}

struct ReadRecordsAPIIntent: AppIntent {
    static let title = LocalizedStringResource("Read records with a token", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource(
            "Returns the records of the open book in a period as JSON. It needs a token with read rights.",
            table: "AppIntents"))
    static let supportedModes: IntentModes = .background

    @Parameter(title: LocalizedStringResource("Token", table: "AppIntents"))
    var token: String
    @Parameter(title: LocalizedStringResource("From", table: "AppIntents"), kind: .date)
    var from: Date
    @Parameter(title: LocalizedStringResource("Through", table: "AppIntents"), kind: .date)
    var through: Date

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        do {
            guard let store = NativePersonalAPILocation.store else { throw NativePersonalAPIError.unknown }
            _ = try store.authorize(token, for: .read, at: Date())
        } catch {
            return .result(value: "", dialog: NativePersonalAPILocation.dialog(error))
        }
        guard !NativePersonalAPILocation.appLocked else {
            return .result(value: "", dialog: NativePersonalAPILocation.lockedDialog)
        }
        guard let start = SystemSurfaceDisplay.financialDay(from, timeZone: .current),
            let end = SystemSurfaceDisplay.financialDay(through, timeZone: .current),
            let book = try? await Self.openBook()
        else {
            return .result(
                value: "",
                dialog: IntentDialog(LocalizedStringResource("Open Veyrandi, then try again.", table: "AppIntents")))
        }
        let rows = NativePersonalAPIRecords.rows(in: book, from: start, through: end)
        let json = (try? NativePersonalAPIRecords.json(rows)).flatMap { String(bytes: $0, encoding: .utf8) } ?? "[]"
        return .result(
            value: json,
            dialog: IntentDialog(LocalizedStringResource("\(rows.count) records", table: "AppIntents")))
    }

    /// The book that is open in the app, read from its store. Isolated test stores are not reachable.
    static func openBook() async throws -> LedgerBook {
        let base = try NativeStoreConfiguration.current()
        guard base.isolatedNamespace == nil else { throw DomainValidationError.scopeMismatch }
        let registry = try await base.registry().read()
        guard let book = registry.books.first(where: { $0.spaceID == registry.selectedSpaceID }) else {
            throw DomainValidationError.scopeMismatch
        }
        var selected = base
        selected.selectedBook = book
        let repository = try SwiftDataLedgerRepository(
            storeURL: selected.activeURL, spaceID: book.spaceID, localOwner: base.localOwner,
            access: NativeSpaceAccessDisk(root: base.rootURL))
        return try await repository.read(spaceID: book.spaceID).ledger
    }
}

struct AddExpenseAPIIntent: AppIntent {
    static let title = LocalizedStringResource("Add an expense with a token", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource(
            "Opens an expense in Veyrandi for review. It needs a token with add rights.", table: "AppIntents"))
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: LocalizedStringResource("Token", table: "AppIntents"))
    var token: String
    @Parameter(title: LocalizedStringResource("Book", table: "AppIntents"))
    var book: FinanceBookEntity
    @Parameter(title: LocalizedStringResource("Account", table: "AppIntents"))
    var account: FinanceAccountEntity
    @Parameter(title: LocalizedStringResource("Amount", table: "AppIntents"))
    var amount: IntentCurrencyAmount
    @Parameter(title: LocalizedStringResource("Note", table: "AppIntents"))
    var note: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            guard let store = NativePersonalAPILocation.store else { throw NativePersonalAPIError.unknown }
            _ = try store.authorize(token, for: .add, at: Date())
        } catch {
            return .result(dialog: NativePersonalAPILocation.dialog(error))
        }
        return .result(
            dialog: try RecordEntryHandoff.submit(
                kind: .expense, book: book, source: account, amount: amount, date: nil, note: note
            ).dialog(asking: $amount))
    }
}

/// "Export records" for the person's own shortcut: a CSV file of the open book in a period, after device
/// authentication. The same cells as a spreadsheet destination.
struct ExportRecordsIntent: AppIntent {
    static let title = LocalizedStringResource("Export records", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Returns the records of the open book in a period as a CSV file.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    static let supportedModes: IntentModes = .background

    @Parameter(title: LocalizedStringResource("From", table: "AppIntents"), kind: .date)
    var from: Date
    @Parameter(title: LocalizedStringResource("Through", table: "AppIntents"), kind: .date)
    var through: Date

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> & ProvidesDialog {
        guard !NativePersonalAPILocation.appLocked else {
            return .result(
                value: IntentFile(data: Data(), filename: "Veyrandi.csv", type: .commaSeparatedText),
                dialog: NativePersonalAPILocation.lockedDialog)
        }
        guard let start = SystemSurfaceDisplay.financialDay(from, timeZone: .current),
            let end = SystemSurfaceDisplay.financialDay(through, timeZone: .current),
            let book = try? await ReadRecordsAPIIntent.openBook()
        else {
            return .result(
                value: IntentFile(data: Data(), filename: "Veyrandi.csv", type: .commaSeparatedText),
                dialog: IntentDialog(LocalizedStringResource("Open Veyrandi, then try again.", table: "AppIntents")))
        }
        let rows = NativePersonalAPIRecords.rows(in: book, from: start, through: end)
        let name = "Veyrandi \(NativePersonalAPIRecords.dateText(start)) \(NativePersonalAPIRecords.dateText(end)).csv"
        return .result(
            value: IntentFile(data: NativeSpreadsheetDelivery.csv(rows), filename: name, type: .commaSeparatedText),
            dialog: IntentDialog(LocalizedStringResource("\(rows.count) records", table: "AppIntents")))
    }
}
