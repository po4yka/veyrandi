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
        name: String, to folder: URL
    ) async throws -> NativeSpreadsheetDelivered {
        let period = String(NativePersonalAPIRecords.dateText(start).prefix(7))
        let file = fileName(space: name, book: request.basis.spaceID.rawValue, period: period)
        let url = folder.appending(path: file)
        let csv = try await request.prepare { try NativeRecordCSV.encode(from: start, through: end, book: $0) }
        try Task.checkCancellation()
        try csv.data.write(to: url, options: .atomic)
        guard try Data(contentsOf: url) == csv.data else { throw CocoaError(.fileWriteUnknown) }
        return request.delivered(fileName: file, rows: csv.rows)
    }

    static func fileName(space: String, book: UUID, period: String) -> String {
        let unsafe = CharacterSet(charactersIn: "/\\:?*\"<>|").union(.controlCharacters)
        let clean = { (text: String) in
            var part = String(text.unicodeScalars.map { unsafe.contains($0) ? "-" : Character($0) }).prefix(60)
                .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
            while part.utf8.count > 100 { part.removeLast() }
            return part
        }
        return "Veyrandi \(clean(space)) \(clean(period)) \(book.uuidString).csv"
    }
}
