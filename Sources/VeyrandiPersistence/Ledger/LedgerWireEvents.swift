import Foundation
import VeyrandiCore

struct LedgerWireComponent: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let purpose: String
    let amount: LedgerWireMoney
    let counterparty: LedgerWireReference?
    init(_ value: EventComponent) {
        id = value.id.rawValue; metadata = .init(value.metadata); purpose = value.purpose.rawValue
        amount = .init(value.amount); counterparty = value.counterparty.map(LedgerWireReference.init)
    }
    func value() throws -> EventComponent {
        guard let kind = ComponentPurpose(rawValue: purpose) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), purpose: kind,
            amount: amount.value(), counterparty: counterparty?.value())
    }
}

struct LedgerWireMovement: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let component: LedgerWireReference
    let unit: LedgerWireReference
    let amount: LedgerWireMoney
    init(_ value: AccountMovement) {
        id = value.id.rawValue; metadata = .init(value.metadata); component = .init(value.component)
        unit = .init(value.accountUnit); amount = .init(value.amount)
    }
    func value(units: [UUID: AccountUnit]) throws -> AccountMovement {
        guard let target = units[unit.id], target.metadata.spaceID.rawValue == unit.space else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: .init(id), metadata: metadata.value(), component: component.value(), unit: target,
            amount: amount.value())
    }
}

struct LedgerWireClassification: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let component: LedgerWireReference
    let amount: LedgerWireMoney
    let category: LedgerWireReference?
    let note: String?
    init(_ value: ClassificationSplit) {
        id = value.id.rawValue; metadata = .init(value.metadata); component = .init(value.component)
        amount = .init(value.amount); category = value.category.map(LedgerWireReference.init); note = value.note
    }
    func value() throws -> ClassificationSplit {
        try .init(
            id: .init(id), metadata: metadata.value(), component: component.value(),
            amount: amount.value(), category: category?.value(), note: note)
    }
}

struct LedgerWireContent: Codable {
    enum Topology: Codable { case local, outgoing(UUID), incoming(UUID) }
    let components: [LedgerWireComponent]
    let movements: [LedgerWireMovement]
    let classifications: [LedgerWireClassification]
    let tags: [LedgerWireTagLink]
    let note: String?
    let rates: [LedgerWireRate]
    let topology: Topology
    let excluded: Bool
    let place: LedgerWireReference?
    let settles: LedgerWireReference?
    let refundLinks: [LedgerWireRefundLink]
    init(_ value: LedgerEventContent) {
        components = value.components.map(LedgerWireComponent.init)
        movements = value.movements.map(LedgerWireMovement.init)
        classifications = value.classifications.map(LedgerWireClassification.init)
        tags = value.tagLinks.map(LedgerWireTagLink.init)
        note = value.annotations.note; rates = value.annotations.conversionRates.map(LedgerWireRate.init)
        excluded = value.annotations.excludedFromReports; place = value.annotations.place.map(LedgerWireReference.init)
        settles = value.annotations.settles.map(LedgerWireReference.init)
        refundLinks = value.annotations.refundLinks.map(LedgerWireRefundLink.init)
        switch value.annotations.transferTopology {
        case .local: topology = .local
        case .bilateralSide(let correlation, let direction):
            topology = direction == .outgoing ? .outgoing(correlation.rawValue) : .incoming(correlation.rawValue)
        }
    }
    func value(units: [UUID: AccountUnit]) throws -> LedgerEventContent {
        let transfer: TransferTopology
        switch topology {
        case .local: transfer = .local
        case .outgoing(let id): transfer = .bilateralSide(correlation: .init(id), direction: .outgoing)
        case .incoming(let id): transfer = .bilateralSide(correlation: .init(id), direction: .incoming)
        }
        return try .init(
            components: components.map { try $0.value() }, movements: movements.map { try $0.value(units: units) },
            classifications: classifications.map { try $0.value() }, tagLinks: tags.map { try $0.value() },
            annotations: .init(
                note: note, conversionRates: rates.map { try $0.value() },
                transferTopology: transfer, excludedFromReports: excluded, place: place?.value(),
                settles: settles?.value(), refundLinks: refundLinks.map { try $0.value() }))
    }
}

struct LedgerWireEventOrigin: Codable {
    struct Imported: Codable {
        let id: UUID
        let kind: String
        let label: String
        let quote: String?
        let inferred: [String]
    }

    let agent: String
    let imported: Imported?

    init(_ value: LedgerEventOrigin) {
        agent = value.agent
        imported = value.imported.map {
            .init(
                id: $0.id, kind: $0.sourceKind.rawValue, label: $0.sourceLabel, quote: $0.quote,
                inferred: $0.inferred.map(\.rawValue).sorted())
        }
    }

    func value() throws -> LedgerEventOrigin {
        let source = try imported.map { imported in
            guard let kind = LedgerEventImport.SourceKind(rawValue: imported.kind) else {
                throw LedgerPersistenceError.invalidArchive
            }
            let fields = try imported.inferred.map { name in
                guard let field = LedgerEventImport.Field(rawValue: name) else {
                    throw LedgerPersistenceError.invalidArchive
                }
                return field
            }
            guard Set(fields).count == fields.count else { throw LedgerPersistenceError.invalidArchive }
            return try LedgerEventImport(
                id: imported.id, sourceKind: kind, sourceLabel: imported.label, quote: imported.quote,
                inferred: Set(fields))
        }
        return try LedgerEventOrigin(agent: agent, imported: source)
    }
}

struct LedgerWireEvent: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let dates: LedgerWireDates
    let content: LedgerWireContent
    let bankImportRow: UUID?
    let origin: LedgerWireEventOrigin?
    init(_ value: LedgerEvent) {
        id = value.id.rawValue; metadata = .init(value.metadata); dates = .init(value.dates)
        content = .init(value.content); bankImportRow = value.bankImportRow
        origin = value.origin.map(LedgerWireEventOrigin.init)
    }
    func value(units: [UUID: AccountUnit]) throws -> LedgerEvent {
        try .init(
            id: .init(id), metadata: metadata.value(), dates: dates.value(), content: content.value(units: units),
            bankImportRow: bankImportRow, origin: origin?.value())
    }
}
