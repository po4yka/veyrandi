import VeyrandiCore

enum NativeOverviewQualification {
    static func wasRounded(_ value: ExactQuantity) throws -> Bool {
        guard case .money(let currency) = value.unit else { throw DomainValidationError.currencyMismatch }
        return try value.value.quantized(using: .init(scale: currency.minorUnits)).wasRounded
    }
    static func spending(_ amount: ExactQuantity?, rows: [FinancialReportRow]) throws -> Bool {
        guard let amount else { return false }
        return try rows.contains { ($0.expense || $0.refund) && amount.unit != .money($0.original.currency) }
            || wasRounded(amount)
    }

    static func usesConversion(_ rows: [FinancialReportRow], currency: Currency) -> Bool {
        rows.contains { ($0.income || $0.expense || $0.refund) && $0.original.currency != currency }
    }
}
