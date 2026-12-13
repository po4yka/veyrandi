public import Foundation
public import VeyrandiCore

public struct NativeSpreadsheetDelivered: Hashable, Sendable, Codable {
    public let fileName: String
    public let rows: Int
    public let deliveredAt: Date
}

public struct NativeRecordExport: Sendable {
    let basis: CalculationReadBasis
    private let now: @Sendable () -> Date
    private let access: any NativeSpaceAccessStore
    private let current: @Sendable () async throws -> FinancialEngineRead

    public init(
        basis: CalculationReadBasis, access: any NativeSpaceAccessStore, now: @escaping @Sendable () -> Date,
        current: @escaping @Sendable () async throws -> FinancialEngineRead
    ) {
        self.basis = basis
        self.access = access
        self.now = now
        self.current = current
    }

    @concurrent
    public func prepare<Value: Sendable>(_ render: @Sendable (LedgerBook) throws -> Value) async throws -> Value {
        let book = try await checkedBook()
        let output = try render(book)
        _ = try await checkedBook()
        return output
    }

    func delivered(fileName: String, rows: Int) -> NativeSpreadsheetDelivered {
        .init(fileName: fileName, rows: rows, deliveredAt: now())
    }

    private func checkedBook() async throws -> LedgerBook {
        try Task.checkCancellation()
        let read = try await current()
        guard read.basis == basis else { throw DomainValidationError.conflict }
        try access.require(.export, spaceID: basis.spaceID, at: now())
        try Task.checkCancellation()
        return read.ledger
    }
}

public enum NativeSpreadsheetDelivery {
    @concurrent
    public static func deliver(
        _ request: NativeRecordExport, from start: FinancialDate, through end: FinancialDate,
        to folder: URL
    ) async throws -> NativeSpreadsheetDelivered {
        let file = fileName(book: request.basis.spaceID.rawValue, month: start)
        let url = folder.appending(path: file)
        let csv = try await request.prepare { try NativeRecordCSV.encode(from: start, through: end, book: $0) }
        try Task.checkCancellation()
        try csv.data.write(to: url, options: .atomic)
        guard try Data(contentsOf: url) == csv.data else { throw CocoaError(.fileWriteUnknown) }
        return request.delivered(fileName: file, rows: csv.rows)
    }

    static func fileName(book: UUID, month: FinancialDate) -> String {
        let period = NativePersonalAPIRecords.dateText(month).prefix(7)
        return "Veyrandi \(period) \(book.uuidString).csv"
    }
}
