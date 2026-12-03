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
            if let rows { try await Self.commit(rows, basis: read.basis, repository: repository, at: instant) }
            if let capital {
                let current = try await repository.read(spaceID: SpaceID(content.header.book))
                try await Self.commit(capital, basis: current.basis, repository: repository, at: instant)
            }
            var approved = decision
            approved.state = .approved
            try save(approved, in: id)
            return rows
        }
    }

    public func reject(_ id: UUID, at instant: Date) async throws {
        try await access {
            _ = try submitted(id)
            try save(NativeHistoryDecision(state: .rejected, resolvedAt: instant), in: id)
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
        let pending = content.capital.filter { !saved.contains(uuid(base + [$0.date])) }
        guard !pending.isEmpty else { return nil }
        let operations: [LedgerCommandOperation] = try pending.map { value in
            guard let date = NativeAgentValue.day(value.date) else {
                throw DomainValidationError.invalidState("capital date")
            }
            let currency = try Currency(code: value.currency)
            let money = { (text: String?) throws -> Money? in try text.map { try Money($0, currency: currency) } }
            return .capitalSnapshot(
                try CapitalSnapshot(
                    id: EntityID(uuid(base + [value.date])),
                    metadata: try RecordMetadata(spaceID: book.spaceID, createdAt: instant), date: date,
                    origin: .imported, currency: currency, assets: try money(value.assets),
                    liabilities: try money(value.liabilities), netWorth: try money(value.netWorth)))
        }
        let figures = pending.flatMap { value in
            [value.date, value.currency, value.assets ?? "", value.liabilities ?? "", value.netWorth ?? ""]
        }
        let digest = hex(base + figures)
        return try LedgerCommand(
            identity: .init(operationID: uuid(base + ["operation"]), payloadDigest: digest), operations: operations,
            authorDeviceID: device, detailedHistory: true)
    }

    private static func hex(_ parts: [String]) -> String {
        SHA256.hash(data: Data(parts.joined(separator: "\u{1F}").utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func uuid(_ parts: [String]) -> UUID {
        var bytes = Array(SHA256.hash(data: Data(parts.joined(separator: "\u{1F}").utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x50
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return bytes.withUnsafeBufferPointer { NSUUID(uuidBytes: $0.baseAddress) as UUID }
    }
}
