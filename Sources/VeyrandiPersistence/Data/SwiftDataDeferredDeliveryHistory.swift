import Foundation
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataDeferredDeliveryStore: NativeDataDeliveryHistoryReading {
    public func history(
        spaceIDs: [SpaceID], registry: NativeLocalRegistryRead
    ) async throws -> [NativeDataDeliveryHistory] {
        let selected = Set(spaceIDs)
        guard !selected.isEmpty, selected.count == spaceIDs.count,
            selected.isSubset(of: Set(registry.books.map(\.spaceID)))
        else { throw DomainValidationError.scopeMismatch }
        let identities = try historyIdentities(selected: selected, registry: registry)
        var records: [NativeDataDeliveryHistory] = []
        for identity in identities.sorted(by: { $0.uuidString < $1.uuidString }) {
            guard let record = try await read(artifactID: identity) else { throw DomainValidationError.conflict }
            let kind: NativeDataDeliveryOutputKind
            switch record.prepared.payload {
            case .json: kind = .json
            case .recordCSV: kind = .recordCSV
            case .protectedBackup: kind = .protectedBackup
            }
            records.append(
                try .init(
                    identity: .init(
                        artifactID: identity, registry: record.registry,
                        archiveID: record.prepared.archive.id, capturedAt: record.prepared.archive.capturedAt,
                        revision: record.revision),
                    facts: record.prepared.archive.books.map(\.source),
                    output: .init(kind: kind, bytes: record.prepared.payload.bytes),
                    lifecycle: .init(
                        state: record.state, attemptID: record.attemptID, unknownAttemptID: record.unknownAttemptID)))
        }
        try locked { current in guard current == registry else { throw DomainValidationError.conflict } }
        return records
    }
    private func historyIdentities(selected: Set<SpaceID>, registry: NativeLocalRegistryRead) throws -> [UUID] {
        return try locked { current in
            guard current == registry else { throw DomainValidationError.conflict }
            return try NativeDeferredDeliveryDisk.rows(
                NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            ).compactMap { row in
                let value = try NativeDeferredDeliveryDisk.value(row)
                try NativeDeferredDeliveryDisk.requireIdentity(value.context.registry, current: current)
                guard value.sealed != nil else { return nil as UUID? }
                let scope = Set(value.context.sourceSpaceIDs)
                guard !scope.isDisjoint(with: selected) else { return nil }
                guard scope.isSubset(of: selected) else { throw DomainValidationError.scopeMismatch }
                return value.context.artifactID
            }
        }
    }

}
