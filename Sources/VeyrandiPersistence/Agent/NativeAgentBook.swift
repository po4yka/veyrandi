public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeAgentBook: Sendable {
    let repository: any LedgerRepository
    let space: SpaceID
    let grant: UUID
    let agent: String
    let device: UUID
    let proposals: NativeAgentProposalStore
    let today: @Sendable () throws -> FinancialDate
    let now: @Sendable () -> Date
    let rates: @Sendable () async -> [ExchangeRateBasis]
    let changed: @Sendable () -> Void

    public init(
        repository: any LedgerRepository, space: SpaceID, grant: UUID, agent: String, device: UUID,
        proposals: NativeAgentProposalStore, today: @escaping @Sendable () throws -> FinancialDate,
        now: @escaping @Sendable () -> Date, rates: @escaping @Sendable () async -> [ExchangeRateBasis] = { [] },
        changed: @escaping @Sendable () -> Void = {}
    ) {
        self.repository = repository
        self.space = space
        self.grant = grant
        self.agent = agent
        self.device = device
        self.proposals = proposals
        self.today = today
        self.now = now
        self.rates = rates
        self.changed = changed
    }

    func read() async throws(NativeAgentToolError) -> FinancialEngineRead {
        do {
            return try await repository.read(spaceID: space)
        } catch {
            throw NativeAgentToolError(.unavailable, "The book could not be read.")
        }
    }

    func day() throws(NativeAgentToolError) -> FinancialDate {
        do {
            return try today()
        } catch {
            throw NativeAgentToolError(.unavailable, "The date of today could not be read.")
        }
    }
}

enum NativeAgentValue {
    static func id(_ value: UUID) -> NativeAgentJSON { .string(value.uuidString) }

    static func revision(_ metadata: RecordMetadata) -> NativeAgentJSON {
        .integer(Int(clamping: metadata.revision.rawValue))
    }

    static func state(_ metadata: RecordMetadata) -> NativeAgentJSON {
        if metadata.state.isActive { return "active" }
        return metadata.state.hasFinancialEffect ? "archived" : "trashed"
    }

    static func date(_ value: FinancialDate) -> NativeAgentJSON { .string(NativePersonalAPIRecords.dateText(value)) }

    static func money(_ value: Money) -> NativeAgentJSON {
        ["amount": .string(value.amount.canonicalString), "currency": .string(value.currency.code)]
    }

    static func uuid(_ arguments: NativeAgentJSON, _ field: String) throws(NativeAgentToolError) -> UUID? {
        guard let value = arguments[field], value != .null else { return nil }
        guard let text = value.text, let id = UUID(uuidString: text) else {
            throw NativeAgentToolError(.invalid, "The field \(field) is not an identifier.", items: [.string(field)])
        }
        return id
    }

    static func day(_ arguments: NativeAgentJSON, _ field: String) throws(NativeAgentToolError) -> FinancialDate? {
        guard let value = arguments[field], value != .null else { return nil }
        guard let text = value.text, let date = day(text) else {
            throw NativeAgentToolError(
                .invalid, "The field \(field) is not a date in the form YYYY-MM-DD.", items: [.string(field)])
        }
        return date
    }

    static func day(_ text: String) -> FinancialDate? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
            let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        return FinancialDate(checkedYear: year, month: month, day: day)
    }
}
