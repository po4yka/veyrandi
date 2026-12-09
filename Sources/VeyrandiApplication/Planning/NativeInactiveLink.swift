public import Foundation
public import VeyrandiCore

public struct NativeInactiveLink: Hashable, Sendable, Identifiable {
    public enum Reason: Hashable, Sendable { case removedRecord, aboveRecord, changedRecord }
    public let id: UUID
    public let amount: Money
    public let reason: Reason
    public let recordDate: FinancialDate?
}
