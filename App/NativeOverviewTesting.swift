#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeOverviewTestComposition {
        static func store(
            _ original: any NativeOverviewStore, namespace: UUID?, read: FinancialEngineRead
        ) -> any NativeOverviewStore {
            guard namespace != nil else { return original }
            let arguments = ProcessInfo.processInfo.arguments
            var store = original
            if let index = arguments.firstIndex(of: "-native-test-overview-blocks"),
                arguments.indices.contains(index + 1)
            {
                let names = arguments[index + 1].split(separator: ",").map(String.init)
                let kinds = names.compactMap { name in DashboardBlockKind.allCases.first { "\($0)" == name } }
                store = NativeOverviewSeededStore(original: store, blocks: kinds.map { DashboardBlock(kind: $0) })
            }
            guard let index = arguments.firstIndex(of: "-native-test-overview-recovery"),
                arguments.indices.contains(index + 1),
                let mode = NativeOverviewRecoveryMode(rawValue: arguments[index + 1])
            else { return store }
            return NativeOverviewRecoveryStore(original: store, mode: mode, read: read)
        }
    }
    private struct NativeOverviewSeededStore: NativeOverviewStore {
        let original: any NativeOverviewStore
        let blocks: [DashboardBlock]
        func read(scope: NativeOverviewScope) async throws -> NativeOverviewState {
            let value = try await original.read(scope: scope)
            return value.blocks == NativeOverviewState.defaultBlocks ? try value.replacing(blocks: blocks) : value
        }
        func save(_ value: NativeOverviewState, expectedRevision: Revision) async throws -> NativeOverviewState {
            try await original.save(value, expectedRevision: expectedRevision)
        }
    }
    private enum NativeOverviewRecoveryMode: String, Sendable {
        case delayedRead = "delayed-read", tripConflicts = "trip-conflicts"
    }

    private actor NativeOverviewRecoveryStore: NativeOverviewStore {
        private let original: any NativeOverviewStore
        private let mode: NativeOverviewRecoveryMode
        private let read: FinancialEngineRead
        private var reads = 0
        private var conflicts = 0

        init(original: any NativeOverviewStore, mode: NativeOverviewRecoveryMode, read: FinancialEngineRead) {
            self.original = original; self.mode = mode; self.read = read
        }

        func read(scope: NativeOverviewScope) async throws -> NativeOverviewState {
            try scope.require(read)
            if mode == .delayedRead {
                reads += 1
                if reads == 1 { throw DomainValidationError.invalidState("controlled Overview read") }
                if reads == 2 { try await Task.sleep(for: .seconds(20)) }
            }
            return try await original.read(scope: scope)
        }

        func save(_ value: NativeOverviewState, expectedRevision: Revision) async throws -> NativeOverviewState {
            try value.scope.require(read)
            if mode == .tripConflicts, conflicts < 2 {
                let current = try await original.read(scope: value.scope)
                if value.trips != current.trips {
                    conflicts += 1
                    let concurrent: NativeOverviewState
                    if conflicts == 1 {
                        concurrent = try addingAcceptedEvent(to: current)
                    } else {
                        concurrent = try current.replacing(
                            cashFlowMode: current.cashFlowMode == .overTime ? .flow : .overTime)
                    }
                    _ = try await original.save(concurrent, expectedRevision: current.revision)
                }
            }
            return try await original.save(value, expectedRevision: expectedRevision)
        }

        private func addingAcceptedEvent(to current: NativeOverviewState) throws -> NativeOverviewState {
            let eventID = UUID(uuidString: "76657972-616E-4469-8076-00000000006C")
            guard let eventID,
                read.ledger.events.contains(where: { $0.id.rawValue == eventID && $0.metadata.state.hasFinancialEffect }
                ),
                let first = current.trips.first, !first.linkedEventIDs.contains(eventID)
            else { throw DomainValidationError.invalidState("Overview conflict fixture requires its accepted source") }
            let changed = try first.with(linkedEventIDs: first.linkedEventIDs.union([eventID]))
            try changed.requireValidLinks(in: read, scope: current.scope)
            return try current.replacing(trips: current.trips.map { $0.id == first.id ? changed : $0 })
        }
    }
#endif
