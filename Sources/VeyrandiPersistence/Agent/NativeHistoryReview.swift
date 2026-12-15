import CryptoKit
public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

extension NativeHistoryImportStore {
    @discardableResult
    public func approve(
        _ id: UUID, decision: NativeHistoryDecision, repository: any LedgerRepository, device: UUID,
        timeZone: TimeZone = .current
    ) async throws -> LedgerCommand? {
        try await access { () throws -> LedgerCommand? in
            let content = try submitted(id)
            try requireGrant(content.header)
            let read = try await repository.read(spaceID: SpaceID(content.header.book))
            let evaluation = try NativeHistoryEvaluation(
                header: content.header, rows: content.rows, decision: decision, book: read.ledger)
            let instant = decision.resolvedAt
            if evaluation.command == nil, evaluation.preview?.readyRows.isEmpty == false {
                throw NativeAgentToolError(.conflict, "A planned account name is taken. Reject the import.")
            }
            var book = read.ledger
            let rows = try evaluation.command.map { selection in
                try NativeImportCommand.prepare(
                    selection.preview, file: selection.file, read: read, deviceID: device, instant: instant,
                    timeZone: timeZone)
            }
            if let rows { book = try book.applying(rows, at: instant).book }
            let capital = try Self.capital(content, book: book, device: device, at: instant)
            if let capital { _ = try book.applying(capital, at: instant) }
            let parts = try (rows.map { try NativeImportCommand.parts($0) } ?? []) + [capital].compactMap(\.self)
            try requireGrant(content.header)
            try save(parts: parts, in: id)
            var approved = decision
            approved.state = .approved
            approved.parts = parts.count
            try save(approved, in: id)
            return rows
        }
    }

    public func add(_ id: UUID, repository: any LedgerRepository, limit: Int? = nil) async throws {
        try await access { try await addLocked(id, repository: repository, limit: limit) }
    }

    private func addLocked(_ id: UUID, repository: any LedgerRepository, limit: Int?) async throws {
        guard let content = try content(id, resolvedRows: false),
            var decision = content.decision, [.approved, .partlyAdded].contains(decision.state)
        else { throw NativeAgentToolError(.conflict, "The import is not approved.") }
        var read = try await repository.read(spaceID: SpaceID(content.header.book))
        let done = Set(read.ledger.journal.map(\.command.identity.operationID))
            .union(read.ledger.execution.purgedOperationIDs)
        var sent = 0
        for index in 0..<decision.parts {
            guard let bytes = try part(index, in: id) else {
                throw NativeAgentToolError(.unavailable, "A part of the import is missing.")
            }
            let command = try NativeLedgerJSON.decodeCommand(bytes, units: read.ledger.units)
            if !done.contains(command.identity.operationID) {
                if let limit, sent >= limit { return }
                let accepted = try await repository.commit(command, expectedBasis: read.basis, at: decision.resolvedAt)
                guard case .committed = accepted.application.result.outcome else {
                    throw DomainValidationError.conflict
                }
                read = accepted.read
                sent += 1
            }
            decision.state = index + 1 == decision.parts ? .added : .partlyAdded
            try save(decision, in: id)
        }
        if decision.parts == 0 {
            decision.state = .added
            try save(decision, in: id)
        }
    }

    public func remove(_ id: UUID, repository: any LedgerRepository, device: UUID, at instant: Date) async throws {
        try await access {
            guard let content = try content(id, resolvedRows: false) else {
                throw NativeAgentToolError(.conflict, "The import is not added.")
            }
            let read = try await repository.read(spaceID: SpaceID(content.header.book))
            guard [.approved, .partlyAdded, .added].contains(content.current(in: read.ledger).state) else {
                throw NativeAgentToolError(.conflict, "The import is not added.")
            }
            if let command = try NativeImportCommand.remove(
                importID: id, book: read.ledger, deviceID: device, operationID: UUID(), at: instant)
            {
                try await Self.commit(command, basis: read.basis, repository: repository, at: instant)
            }
            try save(NativeHistoryDecision(state: .removed, resolvedAt: instant), in: id)
            var header = content.header
            try discardPayload(&header)
        }
    }

    public func reject(_ id: UUID, at instant: Date) async throws {
        try await access {
            _ = try submitted(id)
            try save(NativeHistoryDecision(state: .rejected, resolvedAt: instant), in: id)
        }
    }

    private func requireGrant(_ header: NativeHistoryImport) throws {
        let grant = try historyGrant(header.grant, for: header.book)
        guard grant.revokedAt == nil, now() < grant.expiresAt else {
            try save(
                NativeHistoryDecision(state: .rejected, resolvedAt: grant.revokedAt ?? grant.expiresAt),
                in: header.id)
            throw NativeAgentToolError(.conflict, "The grant ended before review.")
        }
    }

    private func submitted(_ id: UUID) throws -> NativeHistoryContent {
        guard let content = try content(id) else {
            throw NativeAgentToolError(.invalid, "The book holds no import with this identifier.")
        }
        guard content.state == .submitted else {
            throw NativeAgentToolError(.conflict, "The import is \(content.state.rawValue), not submitted.")
        }
        return content
    }

    private static func commit(
        _ command: LedgerCommand, basis: CalculationReadBasis, repository: any LedgerRepository, at instant: Date
    ) async throws {
        let accepted = try await repository.commit(command, expectedBasis: basis, at: instant)
        guard case .committed = accepted.application.result.outcome else { throw DomainValidationError.conflict }
    }

    private static func capital(_ content: NativeHistoryContent, book: LedgerBook, device: UUID, at instant: Date)
        throws -> LedgerCommand?
    {
        let space = book.spaceID.rawValue.uuidString
        let base = [space, content.header.id.uuidString, "capital"]
        let saved = Set(book.capital.snapshots.map(\.id.rawValue))
        let pending = content.capital.filter {
            !saved.contains(
                NativeImportCommand.capitalID(space: book.spaceID, importID: content.header.id, key: $0.date))
        }
        guard !pending.isEmpty else { return nil }
        let operations: [LedgerCommandOperation] = try pending.map { value in
            guard let date = NativeAgentValue.day(value.date) else {
                throw DomainValidationError.invalidState("capital date")
            }
            let currency = try Currency(code: value.currency)
            let money = { (text: String?) throws -> Money? in try text.map { try Money($0, currency: currency) } }
            return .capitalSnapshot(
                try CapitalSnapshot(
                    id: EntityID(
                        NativeImportCommand.capitalID(
                            space: book.spaceID, importID: content.header.id,
                            key: NativePersonalAPIRecords.dateText(date))),
                    metadata: try RecordMetadata(spaceID: book.spaceID, createdAt: instant), date: date,
                    origin: .imported, currency: currency, assets: try money(value.assets),
                    liabilities: try money(value.liabilities), netWorth: try money(value.netWorth), estimates: .exact))
        }
        let figures = pending.flatMap { value in
            [value.date, value.currency, value.assets ?? "", value.liabilities ?? "", value.netWorth ?? ""]
        }
        let digest = hex(base + figures)
        return try LedgerCommand(
            identity: .init(
                operationID: NativeImportCommand.capitalID(
                    space: book.spaceID, importID: content.header.id, key: "operation"), payloadDigest: digest),
            operations: operations,
            authorDeviceID: device, detailedHistory: true)
    }

    private static func hex(_ parts: [String]) -> String {
        SHA256.hash(data: Data(parts.joined(separator: "\u{1F}").utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

extension NativeHistoryContent {
    func current(in ledger: LedgerBook) -> Self {
        guard var decision, decision.state == .removed, ledger.spaceID.rawValue == header.book else { return self }
        let hasRecords = ledger.events.contains {
            $0.origin?.imported?.id == header.id && $0.metadata.state.hasFinancialEffect
        }
        guard
            hasRecords
                || ledger.capital.snapshots.contains(where: { snapshot in
                    snapshot.origin == .imported
                        && snapshot.id.rawValue
                            == NativeImportCommand.capitalID(
                                space: ledger.spaceID, importID: header.id,
                                key: NativePersonalAPIRecords.dateText(snapshot.date))
                })
        else { return self }
        decision.state = .added
        return Self(header: header, rows: rows, capital: capital, decision: decision)
    }
}
