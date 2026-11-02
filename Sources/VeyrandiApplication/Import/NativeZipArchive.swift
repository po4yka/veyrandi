import Compression
import Foundation

/// Reads the stored and deflated entries of a ZIP archive through its central directory. A workbook needs no other
/// ZIP feature; an encrypted entry or a ZIP64 archive is unreadable.
struct NativeZipArchive {
    private struct Entry {
        let method: UInt16
        let flags: UInt16
        let compressedSize: Int
        let size: Int
        let localOffset: Int
    }

    private let bytes: [UInt8]
    private let entries: [String: Entry]

    init(_ data: Data) throws {
        bytes = [UInt8](data)
        entries = try Self.directory(bytes)
    }

    var names: [String] { Array(entries.keys) }

    func data(_ name: String) throws -> Data? {
        guard let entry = entries[name] else { return nil }
        guard entry.flags & 1 == 0 else { throw NativeBankFileError.lockedWorkbook }
        let header = entry.localOffset
        guard Self.u32(bytes, header) == 0x0403_4b50 else { throw NativeBankFileError.unreadable }
        let start = header + 30 + Int(Self.u16(bytes, header + 26)) + Int(Self.u16(bytes, header + 28))
        guard start >= 0, start + entry.compressedSize <= bytes.count else { throw NativeBankFileError.unreadable }
        let slice = Array(bytes[start..<(start + entry.compressedSize)])
        switch entry.method {
        case 0: return Data(slice)
        case 8: return try Self.inflate(slice, size: entry.size)
        default: throw NativeBankFileError.unreadable
        }
    }

    private static func directory(_ bytes: [UInt8]) throws -> [String: Entry] {
        guard bytes.count >= 22 else { throw NativeBankFileError.unreadable }
        let lowest = max(0, bytes.count - 22 - 65_535)
        guard
            let end = stride(from: bytes.count - 22, through: lowest, by: -1).first(where: {
                u32(bytes, $0) == 0x0605_4b50
            })
        else { throw NativeBankFileError.unreadable }
        let count = Int(u16(bytes, end + 10))
        var offset = Int(u32(bytes, end + 16))
        var entries: [String: Entry] = [:]
        for _ in 0..<count {
            guard offset + 46 <= bytes.count, u32(bytes, offset) == 0x0201_4b50 else {
                throw NativeBankFileError.unreadable
            }
            let nameLength = Int(u16(bytes, offset + 28))
            let extra = Int(u16(bytes, offset + 30)) + Int(u16(bytes, offset + 32))
            guard offset + 46 + nameLength <= bytes.count else { throw NativeBankFileError.unreadable }
            let name = String(bytes: bytes[(offset + 46)..<(offset + 46 + nameLength)], encoding: .utf8) ?? ""
            entries[name] = Entry(
                method: u16(bytes, offset + 10), flags: u16(bytes, offset + 8),
                compressedSize: Int(u32(bytes, offset + 20)), size: Int(u32(bytes, offset + 24)),
                localOffset: Int(u32(bytes, offset + 42)))
            offset += 46 + nameLength + extra
        }
        return entries
    }

    /// Raw DEFLATE through the Compression framework. The declared size bounds the output; a larger stream fails.
    private static func inflate(_ input: [UInt8], size: Int) throws -> Data {
        guard size > 0 else { return Data() }
        guard size <= 64 * 1_024 * 1_024 else { throw NativeBankFileError.unreadable }
        var output = [UInt8](repeating: 0, count: size)
        let written = input.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { target -> Int in
                guard let from = source.baseAddress, let into = target.baseAddress else { return 0 }
                return compression_decode_buffer(into, size, from, input.count, nil, COMPRESSION_ZLIB)
            }
        }
        guard written == size else { throw NativeBankFileError.unreadable }
        return Data(output)
    }

    static func u16(_ bytes: [UInt8], _ offset: Int) -> UInt16 {
        guard offset >= 0, offset + 2 <= bytes.count else { return 0 }
        return UInt16(bytes[offset]) | UInt16(bytes[offset + 1]) << 8
    }

    static func u32(_ bytes: [UInt8], _ offset: Int) -> UInt32 {
        guard offset >= 0, offset + 4 <= bytes.count else { return 0 }
        return UInt32(u16(bytes, offset)) | UInt32(u16(bytes, offset + 2)) << 16
    }
}
