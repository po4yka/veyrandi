public import VeyrandiCore

public struct NativeWaitCandidate: Hashable, Sendable, Identifiable {
    public let event: EntityID<LedgerEvent>
    public let day: FinancialDate
    public let amount: Money
    public let payee: String?
    public var id: EntityID<LedgerEvent> { event }
}
