import Foundation

/// Reads named streams of an OLE compound file (the container of XLS workbooks and of password-protected XLSX
/// workbooks). Streams under the mini-stream cutoff come from the mini stream.
struct NativeCompoundFile {
    private struct DirectoryEntry {
        let name: String
        let type: UInt8
        let start: UInt32
        let size: Int
    }

    private static let signature: [UInt8] = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]
    private static let endOfChain: UInt32 = 0xFFFF_FFFE
    private let bytes: [UInt8]
    private let sectorSize: Int
    private let fat: [UInt32]
    private let entries: [DirectoryEntry]
    private let miniFAT: [UInt32]
    private let miniStream: [UInt8]
    private let cutoff: Int

    static func isCompoundFile(_ data: Data) -> Bool { data.starts(with: signature) }

    init(_ data: Data) throws {
        bytes = [UInt8](data)
        guard bytes.count >= 512, bytes.starts(with: Self.signature) else { throw NativeBankFileError.unreadable }
        let shift = Int(NativeZipArchive.u16(bytes, 30))
        guard shift == 9 || shift == 12 else { throw NativeBankFileError.unreadable }
        sectorSize = 1 << shift
        cutoff = Int(NativeZipArchive.u32(bytes, 56))
        let table = try Self.allocationTable(bytes, sectorSize: sectorSize)
        fat = table
        let size = sectorSize
        let directory = try Self.chain(bytes, start: NativeZipArchive.u32(bytes, 48), fat: fat, sectorSize: sectorSize)
        entries = stride(from: 0, to: directory.count - 127, by: 128).map { offset in
            let length = max(0, min(64, Int(NativeZipArchive.u16(directory, offset + 64))) - 2)
            let units = (0..<(length / 2)).map { NativeZipArchive.u16(directory, offset + $0 * 2) }
            return DirectoryEntry(
                name: String(decoding: units, as: UTF16.self), type: directory[offset + 66],
                start: NativeZipArchive.u32(directory, offset + 116),
                size: Int(NativeZipArchive.u32(directory, offset + 120)))
        }
        let miniStart = NativeZipArchive.u32(bytes, 60)
        miniFAT = try Self.words(Self.chain(bytes, start: miniStart, fat: table, sectorSize: size))
        let root = entries.first { $0.type == 5 }
        let file = bytes
        miniStream = try root.map { try Self.chain(file, start: $0.start, fat: table, sectorSize: size) } ?? []
    }

    func hasStream(_ name: String) -> Bool { entries.contains { $0.type == 2 && $0.name == name } }

    func stream(_ name: String) throws -> [UInt8]? {
        guard let entry = entries.first(where: { $0.type == 2 && $0.name == name }) else { return nil }
        let data: [UInt8]
        if entry.size < cutoff {
            data = try Self.chain(miniStream, start: entry.start, fat: miniFAT, sectorSize: 64, offset: 0)
        } else {
            data = try Self.chain(bytes, start: entry.start, fat: fat, sectorSize: sectorSize)
        }
        guard data.count >= entry.size else { throw NativeBankFileError.unreadable }
        return Array(data.prefix(entry.size))
    }

    /// The file allocation table from the header DIFAT entries and the DIFAT sector chain.
    private static func allocationTable(_ bytes: [UInt8], sectorSize: Int) throws -> [UInt32] {
        var sectors = (0..<109).map { NativeZipArchive.u32(bytes, 76 + $0 * 4) }.filter { $0 < 0xFFFF_FFFA }
        var next = NativeZipArchive.u32(bytes, 68)
        var visited: Set<UInt32> = []
        let count = bytes.count / sectorSize
        while next < 0xFFFF_FFFA {
            let offset = sectorSize * (Int(next) + 1)
            guard visited.insert(next).inserted, offset + sectorSize <= bytes.count else {
                throw NativeBankFileError.unreadable
            }
            let per = sectorSize / 4 - 1
            sectors += (0..<per).map { NativeZipArchive.u32(bytes, offset + $0 * 4) }.filter { $0 < 0xFFFF_FFFA }
            next = NativeZipArchive.u32(bytes, offset + per * 4)
        }
        guard sectors.count <= count, Set(sectors).count == sectors.count else { throw NativeBankFileError.unreadable }
        return words(
            sectors.flatMap { sector -> [UInt8] in
                let offset = sectorSize * (Int(sector) + 1)
                guard offset + sectorSize <= bytes.count else { return [] }
                return Array(bytes[offset..<(offset + sectorSize)])
            })
    }

    private static func chain(
        _ bytes: [UInt8], start: UInt32, fat: [UInt32], sectorSize: Int, offset: Int? = nil
    ) throws -> [UInt8] {
        var result: [UInt8] = []
        var sector = start
        var visited: Set<UInt32> = []
        while sector != endOfChain, sector < 0xFFFF_FFFA {
            guard visited.insert(sector).inserted, Int(sector) < fat.count else {
                throw NativeBankFileError.unreadable
            }
            let begin = (offset ?? sectorSize) + Int(sector) * sectorSize
            guard begin >= 0, begin + sectorSize <= bytes.count else { throw NativeBankFileError.unreadable }
            result += bytes[begin..<(begin + sectorSize)]
            sector = fat[Int(sector)]
        }
        return result
    }

    private static func words(_ bytes: [UInt8]) -> [UInt32] {
        stride(from: 0, to: bytes.count - 3, by: 4).map { NativeZipArchive.u32(bytes, $0) }
    }
}
