public import Foundation
public import VeyrandiCore

public struct NativeRecordSplitPart: Hashable, Sendable {
    public let amount: Money
    public let category: ScopedReference<VeyrandiCore.Category>?
    /// The trimmed note of the part, or nil when it is empty.
    public let note: String?
    public init(amount: Money, category: ScopedReference<VeyrandiCore.Category>?, note: String? = nil) {
        self.amount = amount
        self.category = category
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.note = trimmed.isEmpty ? nil : trimmed
    }
}

/// An expense split classifies parts of one component. It moves no money and stays one record, so Trash, reports and
/// the account keep one total. The first part keeps the original classification identity and its evidence links.
public enum NativeRecordSplit {
    public static let maximumParts = 6

    public static func canSplit(_ event: LedgerEvent) -> Bool {
        guard event.metadata.state.isActive, event.components.count == 1, event.components[0].purpose == .expense,
            event.content.annotations.transferTopology == .local, event.content.annotations.settles == nil
        else { return false }
        return !isSplit(event)
    }

    public static func isSplit(_ event: LedgerEvent) -> Bool { event.content.classifications.count > 1 }

    /// What is left of the record after `amounts`. It is negative when the parts are too large.
    public static func remainder(of event: LedgerEvent, amounts: [Money]) throws -> Money? {
        guard let total = event.components.first?.amount else { return nil }
        return try amounts.reduce(total) { try $0.subtracting($1) }
    }

    public static func prepare(  // swiftlint:disable:this function_parameter_count
        _ event: LedgerEvent, parts: [NativeRecordSplitPart], book: LedgerBook, deviceID: UUID, operationID: UUID,
        at instant: Date
    ) throws -> LedgerCommand {
        try NativeRecordCommand.requireCurrent(event, in: book)
        guard canSplit(event), let component = event.components.first else {
            throw DomainValidationError.invalidState("split source")
        }
        guard (2...maximumParts).contains(parts.count) else { throw DomainValidationError.invalidValue("split parts") }
        guard try remainder(of: event, amounts: parts.map(\.amount))?.isZero == true else {
            throw DomainValidationError.invalidValue("split total")
        }
        for part in parts {
            guard let category = part.category else { continue }
            try category.require(spaceID: book.spaceID)
            guard
                book.catalog.categories.contains(where: {
                    $0.id == category.id && $0.metadata.state.isActive
                        && $0.applicability.permits(.expense, direction: .outgoing)
                })
            else { throw DomainValidationError.missingReference("split category") }
        }
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        let original = event.content.classifications.first
        let splits = try parts.enumerated().map { index, part in
            try ClassificationSplit(
                id: index == 0 ? original?.id ?? .init() : .init(),
                metadata: index == 0 ? original?.metadata ?? component.metadata : component.metadata,
                component: reference, amount: part.amount, category: part.category, note: part.note)
        }
        let corrected = try NativeRecordCommand.event(event) { $0.with(classifications: splits) }
        let intent =
            ["split", event.id.rawValue.uuidString]
            + parts.flatMap {
                [$0.amount.amount.canonicalString, $0.category?.id.rawValue.uuidString ?? "", $0.note ?? ""]
            }
        return try NativeRecordCommand.correcting(
            [corrected], intent: intent, book: book, deviceID: deviceID, operationID: operationID, at: instant)
    }

    public static func undo(
        _ event: LedgerEvent, book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        try NativeRecordCommand.requireCurrent(event, in: book)
        guard isSplit(event) else { throw DomainValidationError.invalidState("split source") }
        let original = try original(of: event, in: book)
        let kept = Set(original.map(\.id))
        let parts = Set(event.content.classifications.map(\.id))
        let links = event.content.tagLinks.filter { link in
            if case .split(let split) = link.target { return !parts.contains(split.id) || kept.contains(split.id) }
            return true
        }
        let corrected = try NativeRecordCommand.event(event) { $0.with(classifications: original, tagLinks: links) }
        return try NativeRecordCommand.correcting(
            [corrected], intent: ["undo split", event.id.rawValue.uuidString], book: book, deviceID: deviceID,
            operationID: operationID, at: instant)
    }

    /// The classification before the split, from the record's retained history. A record that was first saved as a
    /// split has none, so its whole amount takes the category of the first part.
    private static func original(of event: LedgerEvent, in book: LedgerBook) throws -> [ClassificationSplit] {
        let target = LedgerEntityReference.event(.init(spaceID: book.spaceID, id: event.id))
        let history = book.revisions.filter { $0.target == target }.sorted { $0.revision > $1.revision }
        for record in history {
            if case .event(let content, _)? = record.detailedChange?.before, content.classifications.count <= 1 {
                return content.classifications
            }
        }
        guard let first = event.content.classifications.first, let component = event.components.first else { return [] }
        guard first.category != nil else { return [] }
        return [
            try ClassificationSplit(
                id: first.id, metadata: first.metadata, component: first.component, amount: component.amount,
                category: first.category)
        ]
    }
}
