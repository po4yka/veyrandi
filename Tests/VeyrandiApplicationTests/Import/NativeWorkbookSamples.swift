import Compression
import Foundation

/// Synthetic workbooks written byte by byte, so the readers are checked against the file formats, not against
/// themselves. 46298 and 46299 are the Excel serial days of 2026-10-03 and 2026-10-04.
enum NativeWorkbookSamples {
    static func xlsx() throws -> Data {
        let workbook = """
            <workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">\
            <sheets><sheet name="October" sheetId="1" r:id="rId1"/><sheet name="Hidden" sheetId="2" \
            state="hidden" r:id="rId2"/></sheets></workbook>
            """
        let relationships = """
            <Relationships><Relationship Id="rId1" Target="worksheets/sheet1.xml"/>\
            <Relationship Id="rId2" Target="/xl/worksheets/sheet2.xml"/></Relationships>
            """
        let strings = """
            <sst><si><t>Synthetic bank export</t></si><si><t>Date</t></si><si><r><t>Amo</t></r><r><t>unt</t></r>\
            </si><si><t>Category</t></si><si><t>Gifts</t><rPh><t>ignored</t></rPh></si></sst>
            """
        let styles = """
            <styleSheet><numFmts><numFmt numFmtId="164" formatCode="&quot;EUR&quot; #,##0.00"/></numFmts>\
            <cellXfs><xf numFmtId="0"/><xf numFmtId="14"/><xf numFmtId="164"/></cellXfs></styleSheet>
            """
        let sheet = """
            <worksheet><sheetData><row r="1"><c r="A1" t="s"><v>0</v></c></row>\
            <row r="2"><c r="A2" t="s"><v>1</v></c><c r="B2" t="s"><v>2</v></c><c r="C2" t="s"><v>3</v></c></row>\
            <row r="3"><c r="A3" s="1"><v>46298</v></c><c r="B3" s="2"><v>-25</v></c>\
            <c r="C3" t="inlineStr"><is><t>Food:Cafe</t></is></c></row>\
            <row r="4"><c r="A4" s="1"><v>46299</v></c><c r="B4"><f>SUM(10,2.75)</f><v>12.75</v></c>\
            <c r="C4" t="s"><v>4</v></c></row></sheetData></worksheet>
            """
        return try zip([
            ("xl/workbook.xml", workbook), ("xl/_rels/workbook.xml.rels", relationships),
            ("xl/sharedStrings.xml", strings), ("xl/styles.xml", styles), ("xl/worksheets/sheet1.xml", sheet),
            ("xl/worksheets/sheet2.xml", "<worksheet><sheetData/></worksheet>"),
        ])
    }

    /// Each entry is deflated; the reader ignores the CRC field, so it stays zero.
    /// `packedPrefix` cuts the deflated bytes of the named entries, for an entry that is broken after that point.
    static func zip(_ entries: [(String, String)], packedPrefix: [String: Double] = [:]) throws -> Data {
        var body: [UInt8] = []
        var directory: [UInt8] = []
        for (name, text) in entries {
            let raw = Array(text.utf8)
            var packed = try deflate(raw)
            if let share = packedPrefix[name] { packed = Array(packed.prefix(Int(Double(packed.count) * share))) }
            let offset = body.count
            let common: [UInt8] =
                le16(20) + le16(0) + le16(8) + le16(0) + le16(0) + le32(0) + le32(packed.count) + le32(raw.count)
                + le16(name.utf8.count) + le16(0)
            body += le32(0x0403_4b50) + common + Array(name.utf8) + packed
            directory += le32(0x0201_4b50) + le16(20) + common + le16(0) + le16(0) + le16(0) + le32(0) + le32(offset)
            directory += Array(name.utf8)
        }
        let end =
            le32(0x0605_4b50) + le16(0) + le16(0) + le16(entries.count) + le16(entries.count)
            + le32(directory.count) + le32(body.count) + le16(0)
        return Data(body + directory + end)
    }

    static func deflate(_ input: [UInt8]) throws -> [UInt8] {
        var output = [UInt8](repeating: 0, count: input.count + 1_024)
        let count = compression_encode_buffer(&output, output.count, input, input.count, nil, COMPRESSION_ZLIB)
        guard count > 0 else { throw CocoaError(.coderInvalidValue) }
        return Array(output.prefix(count))
    }

    static func xls() -> Data {
        let strings = ["Date", "Amount", "Payee", "Bakery", "Refund"]
        var sst = le32(strings.count) + le32(strings.count)
        for text in strings { sst += le16(text.count) + [0] + Array(text.utf8) }
        let xf0 = le16(0) + le16(0) + [UInt8](repeating: 0, count: 16)
        let xf1 = le16(0) + le16(14) + [UInt8](repeating: 0, count: 16)
        let bof = { (kind: Int) in record(0x0809, le16(0x0600) + le16(kind) + [UInt8](repeating: 0, count: 12)) }
        let sheetName = Array("Sheet1".utf8)
        var globals = bof(0x0005) + record(0x00E0, xf0) + record(0x00E0, xf1)
        let sheetPosition = globals.count + (4 + 8 + sheetName.count) + (4 + sst.count) + 4
        globals += record(0x0085, le32(sheetPosition) + [0, 0, UInt8(sheetName.count), 0] + sheetName)
        globals += record(0x00FC, sst) + record(0x000A, [])
        var sheet = bof(0x0010)
        for column in 0..<3 { sheet += record(0x00FD, le16(0) + le16(column) + le16(0) + le32(column)) }
        sheet += record(0x0203, le16(1) + le16(0) + le16(1) + le64(46298.0))
        sheet += record(0x027E, le16(1) + le16(1) + le16(0) + le32(Int(UInt32(bitPattern: Int32(-25 << 2 | 2)))))
        sheet += record(0x00FD, le16(1) + le16(2) + le16(0) + le32(3))
        sheet += record(0x0203, le16(2) + le16(0) + le16(1) + le64(46299.0))
        sheet += record(0x0203, le16(2) + le16(1) + le16(0) + le64(12.75))
        sheet += record(0x00FD, le16(2) + le16(2) + le16(0) + le32(4))
        sheet += record(0x000A, [])
        var stream = globals + sheet
        stream += record(0x1234, [UInt8](repeating: 0, count: max(0, 4_200 - stream.count)))
        return compoundFile(name: "Workbook", stream: stream)
    }

    static func encryptedPackage() -> Data {
        compoundFile(name: "EncryptionInfo", stream: [UInt8](repeating: 1, count: 4_200))
    }

    /// One FAT sector (0), one directory sector (1), then the stream from sector 2. The stream is at least
    /// 4096 bytes, so it is not in the mini stream.
    static func compoundFile(name: String, stream: [UInt8]) -> Data {
        let sectors = (stream.count + 511) / 512
        var header = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1] + [UInt8](repeating: 0, count: 16)
        header += le16(0x3E) + le16(3) + le16(0xFFFE) + le16(9) + le16(6) + [UInt8](repeating: 0, count: 10)
        header += le32(1) + le32(1) + le32(0) + le32(4_096) + le32(0xFFFF_FFFE) + le32(0) + le32(0xFFFF_FFFE)
        header += le32(0) + le32(0) + [UInt8](repeating: 0xFF, count: 108 * 4)
        var fat = le32(0xFFFF_FFFD) + le32(0xFFFF_FFFE)
        for index in 0..<sectors { fat += le32(index == sectors - 1 ? 0xFFFF_FFFE : index + 3) }
        fat += [UInt8](repeating: 0xFF, count: 512 - fat.count)
        let directory =
            entry("Root Entry", type: 5, start: 0xFFFF_FFFE, size: 0)
            + entry(name, type: 2, start: 2, size: stream.count)
            + [UInt8](repeating: 0, count: 256)
        let padded = stream + [UInt8](repeating: 0, count: sectors * 512 - stream.count)
        return Data(header + fat + directory + padded)
    }

    static func entry(_ name: String, type: UInt8, start: Int, size: Int) -> [UInt8] {
        var units = name.utf16.flatMap { le16(Int($0)) }
        units += [UInt8](repeating: 0, count: 64 - units.count)
        var entry = units + le16((name.utf16.count + 1) * 2) + [type, 1] + le32(0xFFFF_FFFF) + le32(0xFFFF_FFFF)
        entry += le32(0xFFFF_FFFF) + [UInt8](repeating: 0, count: 36) + le32(start) + le32(size) + le32(0)
        return entry
    }

    static func record(_ type: Int, _ data: [UInt8]) -> [UInt8] { le16(type) + le16(data.count) + data }
    static func le16(_ value: Int) -> [UInt8] { [UInt8(value & 0xFF), UInt8((value >> 8) & 0xFF)] }
    static func le32(_ value: Int) -> [UInt8] { le16(value & 0xFFFF) + le16((value >> 16) & 0xFFFF) }
    static func le64(_ value: Double) -> [UInt8] {
        let bits = value.bitPattern
        return le32(Int(bits & 0xFFFF_FFFF)) + le32(Int(bits >> 32))
    }
}
