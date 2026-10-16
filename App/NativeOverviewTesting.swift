#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// Faults are available only in an explicitly requested, isolated UI-test store.
    enum NativeOverviewTestComposition {
        static func store(
            _ original: any NativeOverviewStore, namespace: UUID?, read: FinancialEngineRead
        ) -> any NativeOverviewStore {
            let arguments = ProcessInfo.processInfo.arguments
            guard namespace != nil, let index = arguments.firstIndex(of: "-native-test-overview-recovery"),
                arguments.indices.contains(index + 1),
                let mode = NativeOverviewRecoveryMode(rawValue: arguments[index + 1])
            else { return original }
            return NativeOverviewRecoveryStore(original: original, mode: mode, read: read)
        }
    }

    private enum NativeOverviewRecoveryMode: String, Sendable {
        case delayedRead = "delayed-read", tripConflicts = "trip-conflicts"
    }

    /// The wrapper changes timing and interleaves real CAS writes; it never fabricates accepted state.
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
                // A bounded window lets the native sheet open before the accepted arrangement arrives.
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
            // The actual backend rejects the caller's stale revision after either interleaving.
            return try await original.save(value, expectedRevision: expectedRevision)
        }

        private func addingAcceptedEvent(to current: NativeOverviewState) throws -> NativeOverviewState {
            let eventID = UUID(uuidString: "76657972-616E-4469-8076-00000000006C")
            guard let eventID,
                read.ledger.events.contains(where: { $0.id.rawValue == eventID && $0.metadata.state.hasFinancialEffect }
                ),
                let first = current.trips.first, !first.linkedEventIDs.contains(eventID)
            else { throw DomainValidationError.invalidState("Overview conflict fixture requires its accepted source") }
            let changed = try NativeOverviewTrip(
                id: first.id, definition: first.definition,
                linkedEventIDs: first.linkedEventIDs.union([eventID]), isClosed: first.isClosed)
            try changed.requireValidLinks(in: read, scope: current.scope)
            return try current.replacing(trips: current.trips.map { $0.id == first.id ? changed : $0 })
        }
    }
#endif
