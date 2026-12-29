import AppIntents
import Foundation
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

enum NativePersonalAPILocation {
    static var store: NativePersonalAPIStore? {
        NativePersonalAPIStore.standard(seal: NativeAutomationKeychain.device.seal)
    }

    static func dialog(_ error: any Error) -> IntentDialog {
        switch error as? NativePersonalAPIError {
        case .expired: IntentDialog(LocalizedStringResource("This token has expired.", table: "AppIntents"))
        case .revoked: IntentDialog(LocalizedStringResource("This token was revoked.", table: "AppIntents"))
        case .scope: IntentDialog(LocalizedStringResource("This token cannot add records.", table: "AppIntents"))
        case .book: IntentDialog(LocalizedStringResource("This token is for another book.", table: "AppIntents"))
        default: IntentDialog(LocalizedStringResource("This token is not valid.", table: "AppIntents"))
        }
    }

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
    @Parameter(title: LocalizedStringResource("From date", table: "AppIntents"), kind: .date)
    var from: Date
    @Parameter(title: LocalizedStringResource("Through", table: "AppIntents"), kind: .date)
    var through: Date

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let grant: NativePersonalAPIGrant
        do {
            guard let store = NativePersonalAPILocation.store else { throw NativePersonalAPIError.unknown }
            grant = try store.authorize(token, for: .read, at: Date())
        } catch {
            return .result(value: "", dialog: NativePersonalAPILocation.dialog(error))
        }
        guard !NativePersonalAPILocation.appLocked else {
            return .result(value: "", dialog: NativePersonalAPILocation.lockedDialog)
        }
        let unavailable = IntentDialog(LocalizedStringResource("Open Veyrandi, then try again.", table: "AppIntents"))
        guard let start = SystemSurfaceDisplay.financialDay(from, timeZone: .current),
            let end = SystemSurfaceDisplay.financialDay(through, timeZone: .current)
        else { return .result(value: "", dialog: unavailable) }
        let json: String, count: Int
        do {
            guard let bookID = grant.book else { throw NativePersonalAPIError.book }
            let request = try await Self.exportRequest(bookID: bookID)
            (json, count) = try await request.prepare { book in
                let rows = NativePersonalAPIRecords.rows(in: book, from: start, through: end)
                return (try Self.json(rows), rows.count)
            }
            guard try NativePersonalAPILocation.store?.authorize(token, for: .read, at: Date()) == grant else {
                throw NativePersonalAPIError.unknown
            }
        } catch let error as NativePersonalAPIError {
            return .result(value: "", dialog: NativePersonalAPILocation.dialog(error))
        } catch is NativeSpaceAccessError {
            return .result(
                value: "",
                dialog: IntentDialog(
                    LocalizedStringResource("Export is unavailable for this book.", table: "AppIntents")))
        } catch {
            NativeFailureLog.record("personal API open book", error)
            return .result(value: "", dialog: unavailable)
        }
        guard !NativePersonalAPILocation.appLocked else {
            return .result(value: "", dialog: NativePersonalAPILocation.lockedDialog)
        }
        return .result(
            value: json, dialog: IntentDialog(LocalizedStringResource("\(count) records", table: "AppIntents")))
    }

    private static func json(_ rows: [NativePersonalAPIRecord]) throws -> String {
        let bytes = try NativePersonalAPIRecords.json(rows)
        guard let text = String(bytes: bytes, encoding: .utf8) else { throw DomainValidationError.scopeMismatch }
        return text
    }

    @concurrent
    static func exportRequest(bookID: UUID?) async throws -> NativeRecordExport {
        let (read, access) = try await openBook()
        guard bookID == nil || bookID == read.basis.spaceID.rawValue else { throw NativePersonalAPIError.book }
        return NativeRecordExport(basis: read.basis, access: access, now: Date.init) {
            let (current, _) = try await openBook()
            guard await !NativePersonalAPILocation.appLocked else { throw NativeSpaceAccessError.accessUnknown }
            return current
        }
    }

    @concurrent
    private static func openBook() async throws -> (FinancialEngineRead, NativeSpaceAccessDisk) {
        let base = try NativeStoreConfiguration.current(readOnly: true)
        guard base.isolatedNamespace == nil else { throw DomainValidationError.scopeMismatch }
        let registry = try await base.registry(readOnly: true).read()
        guard let book = registry.books.first(where: { $0.spaceID == registry.selectedSpaceID }) else {
            throw DomainValidationError.scopeMismatch
        }
        var selected = base
        selected.selectedBook = book
        let access = NativeSpaceAccessDisk(root: base.rootURL)
        try access.require(.read, spaceID: book.spaceID, at: Date())
        let repository = try SwiftDataLedgerRepository(
            storeURL: selected.activeURL, spaceID: book.spaceID, localOwner: base.localOwner,
            allowsWrites: false, storageAllowsSave: false, clock: Date.init)
        let read = try await repository.read(spaceID: book.spaceID)
        guard read.basis.storeID == book.storeID, read.basis.principal == registry.basis.principal,
            try await base.registry(readOnly: true).read() == registry
        else { throw DomainValidationError.scopeMismatch }
        return (read, access)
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
            guard try store.authorize(token, for: .add, at: Date()).book == book.id else {
                throw NativePersonalAPIError.book
            }
        } catch {
            return .result(dialog: NativePersonalAPILocation.dialog(error))
        }
        return .result(
            dialog: try RecordEntryHandoff.check(
                kind: .expense, book: book, source: account, amount: amount, date: nil, note: note
            ).handedOff.dialog(asking: $amount))
    }
}

struct ExportRecordsIntent: AppIntent {
    static let title = LocalizedStringResource("Export records", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Returns the records of the open book in a period as a CSV file.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    static let supportedModes: IntentModes = .background

    @Parameter(title: LocalizedStringResource("From date", table: "AppIntents"), kind: .date)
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
        let empty = IntentFile(data: Data(), filename: "Veyrandi.csv", type: .commaSeparatedText)
        let unavailable = IntentDialog(LocalizedStringResource("Open Veyrandi, then try again.", table: "AppIntents"))
        guard let start = SystemSurfaceDisplay.financialDay(from, timeZone: .current),
            let end = SystemSurfaceDisplay.financialDay(through, timeZone: .current)
        else { return .result(value: empty, dialog: unavailable) }
        let csv: NativeRecordCSV
        do {
            let request = try await ReadRecordsAPIIntent.exportRequest(bookID: nil)
            csv = try await request.prepare { try NativeRecordCSV.encode(from: start, through: end, book: $0) }
        } catch is NativeSpaceAccessError {
            return .result(
                value: empty,
                dialog: IntentDialog(
                    LocalizedStringResource("Export is unavailable for this book.", table: "AppIntents")))
        } catch {
            NativeFailureLog.record("personal API open book", error)
            return .result(value: empty, dialog: unavailable)
        }
        let name = "Veyrandi \(NativePersonalAPIRecords.dateText(start)) \(NativePersonalAPIRecords.dateText(end)).csv"
        guard !NativePersonalAPILocation.appLocked else {
            return .result(value: empty, dialog: NativePersonalAPILocation.lockedDialog)
        }
        return .result(
            value: IntentFile(data: csv.data, filename: name, type: .commaSeparatedText),
            dialog: IntentDialog(LocalizedStringResource("\(csv.records) records", table: "AppIntents")))
    }
}
