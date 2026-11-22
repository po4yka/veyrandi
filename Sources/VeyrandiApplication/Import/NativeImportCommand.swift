import CryptoKit
public import Foundation
public import VeyrandiCore

/// Builds one ledger command for the ready rows of a preview: the new accounts with a zero opening balance, the new
/// groups and categories, then one record for each row. The selection commits as a whole or not at all.
public struct NativeImportCommand {
    let file: NativeImportFile
    let preview: NativeImportPreview
    let book: LedgerBook
    let metadata: RecordMetadata
    let instant: Date
    /// The zone of today, the first possible date of a repeating payment, and of the payment schedules.
    let timeZone: TimeZone

    // swiftlint:disable:next function_parameter_count
    public static func prepare(
        _ preview: NativeImportPreview, file: NativeImportFile, read: FinancialEngineRead, deviceID: UUID,
        instant: Date, timeZone: TimeZone = .current
    ) throws -> LedgerCommand {
        guard preview.canCommit else { throw DomainValidationError.invalidState("import selection") }
        let book = read.ledger
        let builder = Self(
            file: file, preview: preview, book: book,
            metadata: try RecordMetadata(spaceID: book.spaceID, createdAt: instant), instant: instant,
            timeZone: timeZone)
        let operations = try builder.operations()
        let payload =
            [book.spaceID.rawValue.uuidString, file.digest, deviceID.uuidString]
            + [String(instant.timeIntervalSinceReferenceDate), String(reflecting: operations)]
        let digest = SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
        // The operation identity follows the payload, so a prepared import keeps one identity across retries.
        let operationID = NativeImportIdentity.uuid([
            book.spaceID.rawValue.uuidString, file.digest, "operation", digest,
        ])
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest), operations: operations,
            authorDeviceID: deviceID, detailedHistory: true)
        // Exercise all Core rules before the review is kept. The repository repeats them at acceptance.
        _ = try book.applying(command, at: instant)
        return command
    }

    /// Accounts, groups, categories, and parts of a record are new for each prepared command, so an earlier import
    /// of the same file never names them. Records keep the file-derived identity that finds duplicates.
    func id<Entity>(_ role: String, _ key: String) -> EntityID<Entity> {
        let instant = String(instant.timeIntervalSinceReferenceDate)
        return .init(NativeImportIdentity.uuid([book.spaceID.rawValue.uuidString, file.digest, role, key, instant]))
    }

    func operations() throws -> [LedgerCommandOperation] {
        var operations: [LedgerCommandOperation] = []
        var units: [String: AccountUnit] = [:]
        for plan in preview.createdAccounts {
            guard let currency = plan.currency, let date = plan.openingDate else {
                throw DomainValidationError.invalidValue("planned account")
            }
            let account = try Account(id: id("account", plan.key), metadata: metadata, name: plan.name, type: plan.type)
            let unit = try AccountUnit(
                id: id("unit", plan.key), metadata: metadata, account: .init(spaceID: book.spaceID, id: account.id),
                currency: currency)
            let opening = try AccountOpening(
                id: id("opening", plan.key), metadata: metadata, unit: unit,
                amount: Money(ExactDecimal(integer: 0), currency: currency), date: date)
            operations += [.account(account), .unit(unit), .opening(opening)]
            units[plan.key] = unit
        }
        let categories = try catalog()
        operations += categories.operations
        for row in preview.readyRows {
            operations.append(.event(try event(row, units: units, categories: categories.references)))
        }
        return operations + (try repeatOperations(units: units, categories: categories.references))
    }

    private func catalog() throws -> (
        operations: [LedgerCommandOperation], references: [String: ScopedReference<VeyrandiCore.Category>]
    ) {
        var operations: [LedgerCommandOperation] = []
        var groups: [String: ScopedReference<VeyrandiCore.Category>] = [:]
        // Each new category takes the next color after the ones before it in this import.
        var colors = book.catalog.categories.filter(\.metadata.state.isActive).map(\.color)
        func nextColor() -> CategoryColor {
            let color = CategoryColor.next(after: colors)
            colors.append(color)
            return color
        }
        for name in preview.createdGroups {
            let key = NativeImportValues.key(name)
            let group = try VeyrandiCore.Category(
                id: id("group", key), metadata: metadata, name: name, applicability: .both,
                color: nextColor())
            operations.append(.category(group))
            groups[key] = .init(spaceID: book.spaceID, id: group.id)
        }
        var references: [String: ScopedReference<VeyrandiCore.Category>] = [:]
        for plan in preview.createdCategories {
            if let group = groups[plan.key] {
                references[plan.key] = group
                continue
            }
            let parent = plan.existingGroup ?? plan.group.flatMap { groups[NativeImportValues.key($0)] }
            let category = try VeyrandiCore.Category(
                id: id("category", plan.key), metadata: metadata, name: plan.name, parent: parent,
                applicability: plan.applicability, color: nextColor())
            operations.append(.category(category))
            references[plan.key] = .init(spaceID: book.spaceID, id: category.id)
        }
        return (operations, references)
    }

    private func event(
        _ row: NativeImportRow, units: [String: AccountUnit],
        categories: [String: ScopedReference<VeyrandiCore.Category>]
    ) throws -> LedgerEvent {
        guard let amount = row.amount, let date = row.date else { throw DomainValidationError.invalidValue("row") }
        let unit = try unit(of: row, units: units)
        let component = try EventComponent(
            id: id("component", row.id), metadata: metadata, purpose: row.isIncome ? .income : .expense,
            amount: amount, counterparty: row.counterparty)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        let movement = try AccountMovement(
            id: id("movement", row.id), metadata: metadata, component: reference, unit: unit,
            amount: row.isIncome ? amount : amount.negated())
        let category = category(of: row, categories: categories)
        var splits: [ClassificationSplit] = []
        if let category {
            splits.append(
                try ClassificationSplit(
                    id: id("split", row.id), metadata: metadata, component: reference, amount: amount,
                    category: category))
        }
        return try LedgerEvent(
            id: NativeImportIdentity.event(
                space: book.spaceID, digest: file.digest, row: row.id, generation: preview.generation),
            metadata: metadata,
            dates: .init(financialDate: date, bank: .init(booking: date), recordedAt: instant),
            content: .init(
                components: [component], movements: [movement], classifications: splits,
                annotations: .init(note: row.note.isEmpty ? nil : String(row.note.prefix(500)))),
            bankImportRow: NativeImportIdentity.bankRow(digest: file.digest, row: row.id))
    }

    func unit(of row: NativeImportRow, units: [String: AccountUnit]) throws -> AccountUnit {
        let unit: AccountUnit? =
            switch row.account {
            case .existing(let unit): unit
            case .planned(let key): units[key]
            case nil: nil
            }
        guard let unit else { throw DomainValidationError.missingReference("import account") }
        return unit
    }

    func category(
        of row: NativeImportRow, categories: [String: ScopedReference<VeyrandiCore.Category>]
    ) -> ScopedReference<VeyrandiCore.Category>? {
        switch row.category {
        case .existing(let reference): reference
        case .planned(let key): categories[key]
        case nil: nil
        }
    }
}
