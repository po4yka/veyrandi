import Compression
import Foundation

/// Reads the stored and deflated entries of a ZIP archive through its central directory. A workbook needs no other
/// ZIP feature; an encrypted entry or a ZIP64 archive is unreadable. The archive holds the bytes of the file once and
/// never an inflated entry: `stream` inflates an entry into the buffer of its reader.
struct NativeZipArchive {
    private struct Entry {
        let method: UInt16
        let flags: UInt16
        let compressedSize: Int
        let size: Int
        let localOffset: Int
    }

    /// The largest inflated size of one entry. The stream of a larger entry is not opened.
    static let maximumEntrySize = 64 * 1_024 * 1_024

    private let bytes: Data
    private let entries: [String: Entry]

    init(_ data: Data) throws {
        bytes = data
        entries = try Self.directory([UInt8](data.suffix(Self.directoryReach)), total: data.count)
    }

    var names: [String] { Array(entries.keys) }

    /// The bytes of an entry as a stream that is not open yet, or nil when the archive has no such entry.
    func stream(_ name: String) throws -> InputStream? {
        guard let entry = entries[name] else { return nil }
        guard entry.flags & 1 == 0 else { throw NativeBankFileError.lockedWorkbook }
        let header = entry.localOffset
        guard header >= 0, header + 30 <= bytes.count else { throw NativeBankFileError.unreadable }
        let fixed = [UInt8](bytes.dropFirst(header).prefix(30))
        guard Self.u32(fixed, 0) == 0x0403_4b50 else { throw NativeBankFileError.unreadable }
        let start = header + 30 + Int(Self.u16(fixed, 26)) + Int(Self.u16(fixed, 28))
        guard start + entry.compressedSize <= bytes.count, entry.size <= Self.maximumEntrySize,
            entry.method == 0 || entry.method == 8, entry.method == 8 || entry.compressedSize == entry.size
        else { throw NativeBankFileError.unreadable }
        let packed = bytes.dropFirst(start).prefix(entry.compressedSize)
        return NativeZipEntryStream(packed: packed, size: entry.size, deflated: entry.method == 8)
    }

    /// The end record and the central directory stand at the end of the file. A directory that starts before this
    /// reach has more entries than a workbook has.
    private static let directoryReach = 4 * 1_024 * 1_024

    /// `tail` is the end of the file, at most `directoryReach` bytes; `total` is the size of the file.
    private static func directory(_ tail: [UInt8], total: Int) throws -> [String: Entry] {
        let bytes = tail
        let shift = total - tail.count
        guard bytes.count >= 22 else { throw NativeBankFileError.unreadable }
        let lowest = max(0, bytes.count - 22 - 65_535)
        guard
            let end = stride(from: bytes.count - 22, through: lowest, by: -1).first(where: {
                u32(bytes, $0) == 0x0605_4b50
            })
        else { throw NativeBankFileError.unreadable }
        let count = Int(u16(bytes, end + 10))
        var offset = Int(u32(bytes, end + 16)) - shift
        var entries: [String: Entry] = [:]
        for _ in 0..<count {
            guard offset >= 0, offset + 46 <= bytes.count, u32(bytes, offset) == 0x0201_4b50 else {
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

    static func u16(_ bytes: [UInt8], _ offset: Int) -> UInt16 {
        guard offset >= 0, offset + 2 <= bytes.count else { return 0 }
        return UInt16(bytes[offset]) | UInt16(bytes[offset + 1]) << 8
    }

    static func u32(_ bytes: [UInt8], _ offset: Int) -> UInt32 {
        guard offset >= 0, offset + 4 <= bytes.count else { return 0 }
        return UInt32(u16(bytes, offset)) | UInt32(u16(bytes, offset + 2)) << 16
    }
}

/// One archive entry as an input stream. A deflated entry inflates through the Compression framework into the
/// buffer that the reader gives, so the memory of a read is that buffer and not the size of the entry. The declared
/// size bounds the output: the read ends there, and a stream that ends with fewer bytes is an error.
final class NativeZipEntryStream: InputStream {
    static let bufferSize = 64 * 1_024

    private let packed: Data
    private let deflated: Bool
    /// The declared bytes that the reader did not get yet.
    private var remaining: Int
    private var consumed = 0
    private var decoder: UnsafeMutablePointer<compression_stream>?
    private var status: Stream.Status = .notOpen
    private var failure: (any Error)?

    init(packed: Data, size: Int, deflated: Bool) {
        self.packed = packed
        self.deflated = deflated
        remaining = size
        super.init(data: Data())
    }

    deinit { close() }

    override var streamStatus: Stream.Status { status }
    override var streamError: (any Error)? { failure }
    override var hasBytesAvailable: Bool { status == .open }

    override func open() {
        guard status == .notOpen else { return }
        if deflated {
            let stream = UnsafeMutablePointer<compression_stream>.allocate(capacity: 1)
            guard compression_stream_init(stream, COMPRESSION_STREAM_DECODE, COMPRESSION_ZLIB) == COMPRESSION_STATUS_OK
            else {
                stream.deallocate()
                return fail()
            }
            decoder = stream
        }
        status = .open
    }

    override func close() {
        if let decoder {
            compression_stream_destroy(decoder)
            decoder.deallocate()
        }
        decoder = nil
        if status != .error { status = .closed }
    }

    override func read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength len: Int) -> Int {
        guard status == .open, len > 0 else { return status == .error ? -1 : 0 }
        let count = deflated ? inflate(into: buffer, length: len) : copy(into: buffer, length: len)
        guard let count else {
            fail()
            return -1
        }
        remaining -= count
        if count == 0 { status = .atEnd }
        return count
    }

    override func getBuffer(
        _ buffer: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>, length len: UnsafeMutablePointer<Int>
    ) -> Bool { false }
    override func property(forKey key: Stream.PropertyKey) -> Any? { nil }
    override func setProperty(_ property: Any?, forKey key: Stream.PropertyKey) -> Bool { false }
    override func schedule(in aRunLoop: RunLoop, forMode mode: RunLoop.Mode) {}
    override func remove(from aRunLoop: RunLoop, forMode mode: RunLoop.Mode) {}

    private func fail() {
        failure = NativeBankFileError.unreadable
        status = .error
    }

    private func copy(into buffer: UnsafeMutablePointer<UInt8>, length: Int) -> Int? {
        let count = min(length, packed.count - consumed)
        guard count > 0 else { return remaining == 0 ? 0 : nil }
        packed.dropFirst(consumed).prefix(count).copyBytes(to: buffer, count: count)
        consumed += count
        return count
    }

    /// The next inflated bytes, 0 at the end of an entry that gave its declared size, or nil for a broken entry.
    private func inflate(into buffer: UnsafeMutablePointer<UInt8>, length: Int) -> Int? {
        guard let decoder else { return nil }
        guard remaining > 0 else { return 0 }
        return packed.withUnsafeBytes { raw -> Int? in
            guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return nil }
            let left = raw.count - consumed
            decoder.pointee.src_ptr = base + consumed
            decoder.pointee.src_size = left
            decoder.pointee.dst_ptr = buffer
            decoder.pointee.dst_size = min(length, remaining)
            let result = compression_stream_process(decoder, Int32(COMPRESSION_STREAM_FINALIZE.rawValue))
            consumed += left - decoder.pointee.src_size
            let written = min(length, remaining) - decoder.pointee.dst_size
            switch result {
            case COMPRESSION_STATUS_OK where written > 0: return written
            // The end of the stream with fewer bytes than the entry declares is a broken entry.
            case COMPRESSION_STATUS_END where written == remaining: return written
            default: return nil
            }
        }
    }
}
