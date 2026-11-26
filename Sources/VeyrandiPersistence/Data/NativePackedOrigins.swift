import Compression
import Foundation
import VeyrandiApplication

struct NativePackedOrigins: Codable {
    private struct History: Codable { let sources: [NativeDataWireOrigin] }
    let expandedBytes: Int
    private let data: Data

    init(_ sources: [NativeDataOriginalSource]) throws {
        guard !sources.isEmpty else { expandedBytes = 0; data = Data(); return }
        let history = try History(sources: sources.map(NativeDataWireOrigin.init))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(history)
        guard bytes.count <= NativeBackupLimits.retainedBytes else { throw NativeBackupProtectionError.tooLarge }
        expandedBytes = bytes.count
        data = try Self.transform(bytes, operation: .compress, limit: NativeBackupLimits.retainedBytes)
    }

    func sources() throws -> [NativeDataOriginalSource] {
        if expandedBytes == 0 && data.isEmpty { return [] }
        guard (1...NativeBackupLimits.retainedBytes).contains(expandedBytes) else {
            throw LedgerPersistenceError.invalidArchive
        }
        let bytes = try Self.transform(data, operation: .decompress, limit: expandedBytes)
        guard bytes.count == expandedBytes else { throw LedgerPersistenceError.invalidArchive }
        let history = try JSONDecoder().decode(History.self, from: bytes)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard try NativeStoredJSON.matches(bytes, encoded: encoder.encode(history)) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try history.sources.map { try $0.value() }
    }

    private static func transform(_ bytes: Data, operation: FilterOperation, limit: Int) throws -> Data {
        var output = Data()
        let filter = try OutputFilter(operation, using: .lzfse) { chunk in
            guard let chunk else { return }
            guard chunk.count <= limit - output.count else { throw LedgerPersistenceError.invalidArchive }
            output.append(chunk)
        }
        try filter.write(bytes)
        try filter.finalize()
        return output
    }
}
