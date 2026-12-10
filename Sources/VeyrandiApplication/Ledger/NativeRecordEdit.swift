public import Foundation
public import VeyrandiCore

public enum NativeRecordEditChange: Hashable, Sendable {
    case category(ScopedReference<VeyrandiCore.Category>?)
    case tags(Set<ScopedReference<Tag>>)
    case addTags(Set<ScopedReference<Tag>>)
    case account(ScopedReference<AccountUnit>)
}

public enum NativeRecordEditSkip: Hashable, Sendable {
    case transfer, fixedPurpose, typeMismatch, split, currency, alreadySet
}

public struct NativeRecordEditPlan: Hashable, Sendable {
    public let command: LedgerCommand?
    public let changed: [LedgerEvent]
    public let skipped: [EntityID<LedgerEvent>: NativeRecordEditSkip]
}

public enum NativeRecordEdit {
    public static func prepare(  // swiftlint:disable:this function_parameter_count
        _ change: NativeRecordEditChange, records: [ScopedReference<LedgerEvent>], book: LedgerBook, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> NativeRecordEditPlan {
        guard !records.isEmpty else { throw DomainValidationError.invalidValue("empty record selection") }
        guard Set(records).count == records.count else { throw DomainValidationError.duplicateIdentity }
        let resolved = try Resolved(change, records: records, book: book)
        var changed: [LedgerEvent] = []
        var skipped: [EntityID<LedgerEvent>: NativeRecordEditSkip] = [:]
        for reference in records {
            try reference.require(spaceID: book.spaceID)
            guard let event = book.events.first(where: { $0.id == reference.id }), event.metadata.state.isActive else {
                throw DomainValidationError.conflict
            }
            switch try resolved.apply(to: event, book: book) {
            case .changed(let value): changed.append(value)
            case .skipped(let reason): skipped[event.id] = reason
            }
        }
        guard !changed.isEmpty else { return .init(command: nil, changed: [], skipped: skipped) }
        let command = try NativeRecordCommand.correcting(
            changed, intent: resolved.intent, book: book, deviceID: deviceID, operationID: operationID, at: instant)
        return .init(command: command, changed: changed, skipped: skipped)
    }

    private enum Outcome {
        case changed(LedgerEvent)
        case skipped(NativeRecordEditSkip)
    }

    private struct Resolved {
        let change: NativeRecordEditChange
        let category: VeyrandiCore.Category?
        let unit: AccountUnit?

        init(_ change: NativeRecordEditChange, records: [ScopedReference<LedgerEvent>], book: LedgerBook) throws {
            self.change = change
            var category: VeyrandiCore.Category?
            var unit: AccountUnit?
            switch change {
            case .category(let reference?):
                try reference.require(spaceID: book.spaceID)
                category = book.catalog.categories.first { $0.id == reference.id && $0.metadata.state.isActive }
                guard category != nil else { throw DomainValidationError.missingReference("current category") }
            case .tags(let tags), .addTags(let tags):
                let ids = Set(records.map(\.id))
                let kept = Set(book.events.filter { ids.contains($0.id) }.flatMap(\.eventTags))
                for tag in tags {
                    try tag.require(spaceID: book.spaceID)
                    guard
                        kept.contains(tag)
                            || book.catalog.tags.contains(where: { $0.id == tag.id && $0.metadata.state.isActive })
                    else {
                        throw DomainValidationError.missingReference("current tag")
                    }
                }
            case .account(let reference):
                try reference.require(spaceID: book.spaceID)
                unit = book.units.first { $0.id == reference.id && $0.metadata.state.isActive }
                guard let unit,
                    book.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
                else { throw DomainValidationError.missingReference("current account") }
            case .category(nil): break
            }
            self.category = category
            self.unit = unit
        }

        var intent: [String] {
            switch change {
            case .category(let value): ["category", value?.id.rawValue.uuidString ?? ""]
            case .tags(let tags): ["tags"] + tags.map(\.id.rawValue.uuidString).sorted()
            case .addTags(let tags): ["add tags"] + tags.map(\.id.rawValue.uuidString).sorted()
            case .account(let value): ["account", value.id.rawValue.uuidString]
            }
        }

        func apply(to event: LedgerEvent, book: LedgerBook) throws -> Outcome {
            guard event.content.annotations.transferTopology == .local else { return .skipped(.transfer) }
            switch change {
            case .category: return try applyCategory(to: event)
            case .tags(let tags): return try apply(tags: tags, to: event)
            case .addTags(let tags): return try apply(tags: event.eventTags.union(tags), to: event)
            case .account: return try applyAccount(to: event, book: book)
            }
        }

        private func skip(_ event: LedgerEvent) -> NativeRecordEditSkip? {
            if event.components.contains(where: { $0.purpose == .transferPrincipal }) { return .transfer }
            let simple = [ComponentPurpose.expense, .income, .refund].contains(event.components[0].purpose)
            return event.components.count == 1 && simple ? nil : .fixedPurpose
        }

        private func applyCategory(to event: LedgerEvent) throws -> Outcome {
            if let reason = skip(event) { return .skipped(reason) }
            let part = event.components[0]
            if NativeRecordSplit.isSplit(event) { return .skipped(.split) }
            let existing = event.content.classifications.first
            guard let category else {
                guard let existing, existing.category != nil else { return .skipped(.alreadySet) }
                let hasTags = event.content.tagLinks.contains {
                    if case .split(let reference) = $0.target { return reference.id == existing.id }
                    return false
                }
                let kept: [ClassificationSplit] =
                    if hasTags || existing.note != nil {
                        [
                            try ClassificationSplit(
                                id: existing.id, metadata: existing.metadata, component: existing.component,
                                amount: existing.amount, category: nil, note: existing.note)
                        ]
                    } else { [] }
                return .changed(try NativeRecordCommand.event(event) { $0.with(classifications: kept) })
            }
            let direction: TransferDirection = part.purpose == .income ? .incoming : .outgoing
            guard category.applicability.permits(part.purpose, direction: direction) else {
                return .skipped(.typeMismatch)
            }
            if existing?.category?.id == category.id { return .skipped(.alreadySet) }
            let split = try ClassificationSplit(
                id: existing?.id ?? .init(), metadata: existing?.metadata ?? part.metadata,
                component: .init(spaceID: part.metadata.spaceID, id: part.id), amount: part.amount,
                category: .init(spaceID: part.metadata.spaceID, id: category.id), note: existing?.note)
            return .changed(try NativeRecordCommand.event(event) { $0.with(classifications: [split]) })
        }

        private func apply(tags: Set<ScopedReference<Tag>>, to event: LedgerEvent) throws -> Outcome {
            guard tags != event.eventTags else { return .skipped(.alreadySet) }
            let target = ClassificationTarget.event(.init(spaceID: event.metadata.spaceID, id: event.id))
            let lower = event.content.tagLinks.filter { $0.target != target && !tags.contains($0.tag) }
            let links = try tags.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map {
                try TagLink(target: target, tag: $0)
            }
            return .changed(try NativeRecordCommand.event(event) { $0.with(tagLinks: links + lower) })
        }

        private func applyAccount(to event: LedgerEvent, book: LedgerBook) throws -> Outcome {
            if let reason = skip(event) { return .skipped(reason) }
            guard let unit else { return .skipped(.alreadySet) }
            guard event.movements.count == 1, let movement = event.movements.first else {
                return .skipped(.fixedPurpose)
            }
            if event.content.annotations.settles != nil || !book.linkedRecords(of: event.id).isEmpty {
                return .skipped(.fixedPurpose)
            }
            if movement.accountUnit.id == unit.id { return .skipped(.alreadySet) }
            guard movement.amount.currency == unit.currency else { return .skipped(.currency) }
            let moved = try AccountMovement(
                id: movement.id, metadata: movement.metadata, component: movement.component, unit: unit,
                amount: movement.amount)
            return .changed(try NativeRecordCommand.event(event) { $0.with(movements: [moved]) })
        }
    }
}
