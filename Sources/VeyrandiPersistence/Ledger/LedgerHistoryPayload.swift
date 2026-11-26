import Compression
import Foundation

enum LedgerHistoryPayload {
    private static let compressedSizes = 512...(2 * 1024 * 1024)

    static func pack(_ json: Data, section: String) -> (bytes: Data, expandedSize: Int) {
        guard section == "journal" || section == "revisions", compressedSizes.contains(json.count)
        else { return (json, 0) }
        var compressed = Data(count: json.count)
        let size = compressed.withUnsafeMutableBytes { output in
            json.withUnsafeBytes { input -> Int in
                guard let source = input.bindMemory(to: UInt8.self).baseAddress,
                    let destination = output.bindMemory(to: UInt8.self).baseAddress
                else { return 0 }
                return compression_encode_buffer(destination, output.count, source, input.count, nil, COMPRESSION_LZ4)
            }
        }
        guard size > 0, size < json.count else { return (json, 0) }
        compressed.removeLast(compressed.count - size)
        return (compressed, json.count)
    }

    static func unpack(_ bytes: Data, expandedSize: Int, section: String) throws -> Data {
        if expandedSize == 0 { return bytes }
        guard section == "journal" || section == "revisions", compressedSizes.contains(expandedSize),
            !bytes.isEmpty, bytes.count < expandedSize
        else { throw LedgerPersistenceError.invalidArchive }
        var json = Data(count: expandedSize + 1)
        let size = json.withUnsafeMutableBytes { output in
            bytes.withUnsafeBytes { input -> Int in
                guard let source = input.bindMemory(to: UInt8.self).baseAddress,
                    let destination = output.bindMemory(to: UInt8.self).baseAddress
                else { return 0 }
                return compression_decode_buffer(destination, output.count, source, input.count, nil, COMPRESSION_LZ4)
            }
        }
        guard size == expandedSize else { throw LedgerPersistenceError.invalidArchive }
        json.removeLast()
        return json
    }
}
