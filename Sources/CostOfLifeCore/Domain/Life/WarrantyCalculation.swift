public enum WarrantyDateStatus: Hashable, Sendable { case notStarted, inDateRange, expired, openEnded, inactive }
public struct WarrantyCalculationRead: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let item: OwnedItem
    public let terms: WarrantyTerms
    public init(context: FinancialCalculationContext, item: OwnedItem, terms: WarrantyTerms) {
        self.context = context; self.item = item; self.terms = terms
    }
}
public struct WarrantyDateSummary: Hashable, Sendable {
    public let read: WarrantyCalculationRead
    public let status: WarrantyDateStatus
    public let daysRemaining: Int?
    public let conditions: String
}
