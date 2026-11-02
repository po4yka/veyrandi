import Foundation
import VeyrandiCore

struct LedgerWireTemplate: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let currency: String
    let purpose: String?
    let account: LedgerWireReference?
    let amount: LedgerWireMoney?
    let dates: LedgerWireDates?
    let category: LedgerWireReference?
    let note: String?
    let excluded: Bool
    let payee: LedgerWireReference?
    let tags: [LedgerWireReference]
    let attachments: [LedgerWireReference]
    let contexts: [LedgerWireReference]
    let place: LedgerWireReference?
    init(_ value: EntryTemplate) {
        id = value.id.rawValue
        metadata = .init(value.metadata)
        name = value.name
        currency = value.currency.code
        purpose = value.candidate.purpose?.rawValue
        account = value.candidate.accountUnit.map(LedgerWireReference.init)
        amount = value.candidate.amount.map(LedgerWireMoney.init)
        dates = value.candidate.dates.map(LedgerWireDates.init)
        category = value.candidate.category.map(LedgerWireReference.init)
        note = value.details.note
        excluded = value.details.excludedFromReports
        let links = value.details.associations
        payee = links.counterparty.map(LedgerWireReference.init)
        place = links.place.map(LedgerWireReference.init)
        tags = Self.references(links.tags)
        attachments = Self.references(links.attachments)
        contexts = Self.references(links.contexts)
    }
    private static func references<T>(_ values: Set<ScopedReference<T>>) -> [LedgerWireReference] {
        values.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map(LedgerWireReference.init)
    }
    func value() throws -> EntryTemplate {
        let kind = purpose.flatMap(ComponentPurpose.init(rawValue:))
        guard purpose == nil || kind != nil else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), name: name, currency: Currency(code: currency),
            candidate: .init(
                purpose: kind, accountUnit: account?.value(), amount: amount?.value(),
                dates: dates?.value(), category: category?.value()),
            details: .init(
                note: note, excludedFromReports: excluded,
                associations: .init(
                    counterparty: payee?.value(), tags: Set(tags.map { $0.value() }),
                    attachments: Set(attachments.map { $0.value() }), contexts: Set(contexts.map { $0.value() }),
                    place: place?.value())))
    }
}
