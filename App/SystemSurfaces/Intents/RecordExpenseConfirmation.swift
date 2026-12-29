import AppIntents
import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

struct RecordExpenseConfirmation: Hashable, Sendable {
    let amount: String
    let figure: SystemSurfaceAmount?
    let currency: String
    let localeIdentifier: String
    let account: String
    let category: String?
    let date: String
    let book: String
    let note: String?
    let amountsHidden: Bool

    init(
        request: NativeAutomationEntryRequest, catalog: NativeAutomationCatalog, localeIdentifier: String,
        accountName: String = ""
    ) {
        let text = SystemSurfaceText(localeIdentifier: localeIdentifier)
        self.localeIdentifier = localeIdentifier
        currency = request.currency
        figure = catalog.amountsHidden ? nil : Self.money(request).map { SystemSurfaceAmount($0) }
        amountsHidden = catalog.amountsHidden
        amount =
            amountsHidden
            ? text.mask(currencyCode: request.currency)
            : Self.money(request).map { text.money(SystemSurfaceAmount($0), precision: .exact) }
                ?? text.mask(currencyCode: request.currency)
        func name(_ kind: NativeAutomationCatalog.Kind, _ id: UUID?) -> String? {
            guard let id else { return nil }
            return catalog.items.first { $0.kind == kind && $0.id == id.uuidString }?.name
        }
        account = name(.account, request.sourceUnitID) ?? accountName
        category = name(.category, request.categoryID)
        date = text.dayMonth(request.date)
        book = catalog.spaceName
        let trimmed = request.note.trimmingCharacters(in: .whitespacesAndNewlines)
        note =
            trimmed.isEmpty ? nil : amountsHidden ? String(trimmed.map { $0.isNumber ? "•" : $0 }) : trimmed
    }

    static func money(_ request: NativeAutomationEntryRequest) -> Money? {
        guard let currency = Currency(isoCode: request.currency) else { return nil }
        do {
            return try Money(request.amountText, currency: currency)
        } catch {
            return nil
        }
    }

    var offersSave: Bool { !amountsHidden }

    var question: IntentDialog {
        switch (amountsHidden, category) {
        case (true, _):
            IntentDialog(
                LocalizedStringResource(
                    "Amounts are hidden. Edit this expense from \(account) in Veyrandi?", table: "AppIntents"))
        case (false, let category?):
            IntentDialog(
                LocalizedStringResource("Save \(amount) from \(account) in \(category)?", table: "AppIntents"))
        case (false, nil):
            IntentDialog(LocalizedStringResource("Save \(amount) from \(account)?", table: "AppIntents"))
        }
    }
}

extension RecordExpenseIntent {
    enum Choice { case save, edit, cancel }

    @MainActor
    func choose(_ confirmation: RecordExpenseConfirmation) async throws -> Choice {
        let save = IntentChoiceOption(title: LocalizedStringResource("Save", table: "AppIntents"))
        let edit = IntentChoiceOption(title: LocalizedStringResource("Edit", table: "AppIntents"))
        let choice = try await requestChoice(
            between: confirmation.offersSave ? [save, edit, .cancel] : [edit, .cancel],
            dialog: confirmation.question,
            view: RecordExpenseConfirmationView(confirmation: confirmation))
        return choice == save ? .save : choice == edit ? .edit : .cancel
    }
}

struct RecordExpenseConfirmationView: View {
    static let height: CGFloat = 340

    let confirmation: RecordExpenseConfirmation

    var body: some View {
        RecordExpenseConfirmationContent(confirmation: confirmation)
            .frame(maxWidth: .infinity, maxHeight: Self.height, alignment: .topLeading)
    }
}

struct RecordExpenseConfirmationContent: View {
    let confirmation: RecordExpenseConfirmation

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(LocalizedStringResource("Expense", table: "AppIntents"))
                .font(SystemSurfaceFigure.text(.footnote, weight: .medium))
                .foregroundStyle(.secondary)
            SystemSurfaceFigure(
                confirmation.figure, currencyCode: confirmation.currency,
                text: SystemSurfaceText(localeIdentifier: confirmation.localeIdentifier), precision: .exact, size: 34
            )
            .accessibilityLabel(
                confirmation.amountsHidden
                    ? Text(LocalizedStringResource("Amount hidden", table: "AppIntents"))
                    : Text(verbatim: confirmation.amount))
            row(LocalizedStringResource("Account", table: "AppIntents"), Text(verbatim: confirmation.account))
            row(
                LocalizedStringResource("Category", table: "AppIntents"),
                confirmation.category.map { Text(verbatim: $0) }
                    ?? Text(LocalizedStringResource("No category", table: "AppIntents")))
            row(LocalizedStringResource("Date", table: "AppIntents"), Text(verbatim: confirmation.date))
            row(LocalizedStringResource("Book", table: "AppIntents"), Text(verbatim: confirmation.book))
            if let note = confirmation.note {
                row(LocalizedStringResource("Note", table: "AppIntents"), Text(verbatim: note))
            }
        }
        .padding(16)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .environment(\.locale, Locale(identifier: confirmation.localeIdentifier))
        .accessibilityElement(children: .combine)
    }

    private func row(_ title: LocalizedStringResource, _ value: Text) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            value
                .multilineTextAlignment(.trailing)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(SystemSurfaceFigure.text(.body))
    }
}

@MainActor
enum RecordEntrySave {
    enum Outcome {
        case saved
        case notStarted
        case unresolved
    }

    static func mayStart(_ request: NativeAutomationEntryRequest, catalog: NativeAutomationCatalog?) -> Bool {
        guard let catalog else { return false }
        return catalog.spaceID == request.spaceID && !catalog.amountsHidden
    }

    static func save(_ request: NativeAutomationEntryRequest) async -> Outcome {
        guard !NativeLockComposition.storedAuthenticationEnabled(namespace: nil),
            mayStart(request, catalog: NativeAutomationCatalogStore.read())
        else { return .notStarted }
        do {
            let base = try NativeStoreConfiguration.current()
            let books = try await base.registry().read().books
            guard let book = books.first(where: { $0.spaceID.rawValue == request.spaceID }) else {
                return .notStarted
            }
            var selected = base
            selected.selectedBook = book
            let services = try await selected.open()
            let preferences = try await base.personServices()
            let ledger = NativeLedgerComposition.session(services, preferences: preferences, configuration: selected)
            await ledger.load(services.opened)
            guard let read = ledger.financialRead, let money = RecordExpenseConfirmation.money(request) else {
                return .notStarted
            }
            let draft = try request.draft(in: read.ledger, locale: Locale(identifier: "en_US_POSIX"))
            let amounts = NativeEntryAmounts(amount: money)
            let instant = Date()
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: amounts, read: read, deviceID: selected.deviceID, instant: instant)
            let accepted = await ledger.commit(prepared.command, expectedBasis: prepared.basis, at: instant)
            NativeBackgroundSync.Signal.shared.notify()
            return accepted ? .saved : .unresolved
        } catch {
            NativeFailureLog.record("record expense save", error)
            return .notStarted
        }
    }
}
