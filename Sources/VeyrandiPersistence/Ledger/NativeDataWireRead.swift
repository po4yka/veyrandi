import VeyrandiCore

struct NativeDataWireRead: Codable {
    let ledger: LedgerWireBook
    let basis: LedgerWireCalculationBasis
    init(_ value: FinancialEngineRead) throws {
        ledger = try .init(value.ledger)
        basis = .init(value.basis)
    }
    func value() throws -> FinancialEngineRead {
        try .init(ledger: ledger.value(), basis: basis.value())
    }
}
