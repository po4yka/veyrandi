import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiApplication

@Suite("Spreadsheet destination in a folder that the person picks")
struct NativeSpreadsheetDeliveryTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "sheets-\(UUID().uuidString)")

    private struct Access: NativeSpaceAccessStore {
        let record: NativeSpaceAccessRecord
        func read(spaceID: SpaceID) throws -> NativeSpaceAccessRecord? {
            guard record.spaceID == spaceID else { throw NativeSpaceAccessError.accessUnknown }
            return record
        }
        func save(_ record: NativeSpaceAccessRecord) throws { throw NativeSpaceAccessError.notAllowed }
        func remove(spaceID: SpaceID) throws { throw NativeSpaceAccessError.notAllowed }
    }

    private func deliver(_ fixture: NativeRecordFixture, _ book: LedgerBook) async throws
        -> NativeSpreadsheetDelivered
    {
        let read = try fixture.base.read(book)
        let access = Access(record: .init(spaceID: fixture.space, role: .owner, issuedAt: fixture.base.instant))
        let request = NativeRecordExport(
            basis: read.basis, access: access, now: { fixture.base.instant }, current: { read })
        return try await NativeSpreadsheetDelivery.deliver(
            request, from: fixture.day, through: fixture.day, to: folder, using: NativeSelectedFiles())
    }

    @Test("The CSV quotes each cell and keeps a note from starting a formula")
    func csv() throws {
        let fixture = try NativeRecordFixture()
        let original = try fixture.event(.expense, "12.5")
        let event = try LedgerEvent(
            metadata: original.metadata, dates: original.dates,
            content: .init(
                components: original.components, movements: original.movements, annotations: .init(note: "=SUM(A1)")))
        let book = try fixture.book([event])
        let csv = try NativeRecordCSV.encode([event.id], book: book)
        let component = try #require(event.components.first)
        let movement = try #require(event.movements.first)
        let header =
            #""Date","Kind","Amount","Currency","Account","Category","Note","Payee","EventID","ComponentID","#
            + #""MovementID","AllocationID","AllocationAmount","AllocationCurrency","AllocationNote","#
            + #""ComponentAmount","ComponentCurrency""#
        let row =
            #""2026-09-24","expense","-12.5","EUR","[text] Source","","[text] =SUM(A1)","","#
            + #""\#(event.id.rawValue.uuidString)","\#(component.id.rawValue.uuidString)","#
            + #""\#(movement.id.rawValue.uuidString)","","","","","12.5","EUR""#
        #expect(csv.data == Data("\u{FEFF}\(header)\n\(row)\n".utf8))
    }

    @Test("A second delivery of the same period replaces one stable file and checks what it wrote")
    func stableCopy() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "12.5")
        let first = try await deliver(fixture, fixture.book([event]))
        let updated = try fixture.book([event, fixture.event(.income, "14")])
        let second = try await deliver(fixture, updated)
        #expect(first.fileName == second.fileName)
        #expect(second.rows == 2)
        #expect(second.deliveredAt == fixture.base.instant)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == [second.fileName])
        let written = try Data(contentsOf: folder.appending(path: second.fileName))
        #expect(written == (try NativeRecordCSV.encode(from: fixture.day, through: fixture.day, book: updated).data))
    }

    @Test func namesWithTheSameUUIDPrefixStayDistinct() throws {
        let other = try #require(UUID(uuidString: "F00D0000-0000-4000-8000-000000000001"))
        let mine = try #require(UUID(uuidString: "F00D0000-0000-4000-8000-000000000002"))
        let month = try FinancialDate(year: 2026, month: 11, day: 1)
        let first = NativeSpreadsheetDelivery.fileName(book: other, month: month)
        let second = NativeSpreadsheetDelivery.fileName(book: mine, month: month)
        #expect(first == "Veyrandi 2026-11 \(other.uuidString).csv")
        #expect(try first == NativeSpreadsheetDelivery.fileName(book: other, month: month.adding(days: 29)))
        #expect(try first != NativeSpreadsheetDelivery.fileName(book: other, month: month.adding(days: 30)))
        #expect(first != second && first.contains(other.uuidString) && second.contains(mine.uuidString))
    }

    @Test func aDeniedDeliveryCannotOverwriteTheExistingFile() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeRecordFixture()
        let first = try await deliver(fixture, fixture.book([fixture.event(.expense, "4")]))
        let file = folder.appending(path: first.fileName)
        let bytes = try Data(contentsOf: file)
        let updated = try fixture.base.read(fixture.book([fixture.event(.expense, "12")]))
        let access = Access(record: .init(spaceID: fixture.space, role: .editor, issuedAt: fixture.base.instant))
        let denied = NativeRecordExport(
            basis: updated.basis, access: access, now: { fixture.base.instant }, current: { updated })
        await #expect(throws: NativeSpaceAccessError.notAllowed) {
            try await NativeSpreadsheetDelivery.deliver(
                denied, from: fixture.day, through: fixture.day, to: folder, using: NativeSelectedFiles())
        }
        #expect(try Data(contentsOf: file) == bytes)
    }

    @Test("Two books with one name write two files")
    func sameName() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let mine = try NativeRecordFixture(), other = try NativeRecordFixture()
        let firstBook = try mine.book([mine.event(.expense, "4")])
        let secondBook = try other.book([other.event(.income, "3")])
        async let firstResult = deliver(mine, firstBook)
        async let secondResult = deliver(other, secondBook)
        let (first, second) = try await (firstResult, secondResult)
        #expect(first.fileName != second.fileName)
        let firstFile = try Data(contentsOf: folder.appending(path: first.fileName))
        let secondFile = try Data(contentsOf: folder.appending(path: second.fileName))
        #expect(firstFile == (try NativeRecordCSV.encode(firstBook.events.map(\.id), book: firstBook).data))
        #expect(secondFile == (try NativeRecordCSV.encode(secondBook.events.map(\.id), book: secondBook).data))
    }

    @Test("A name with a path character stays inside the folder")
    func safeName() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeRecordFixture()
        let original = try fixture.event(.income, "4")
        let event = try LedgerEvent(
            metadata: original.metadata, dates: original.dates,
            content: .init(
                components: original.components, movements: original.movements,
                annotations: .init(note: "../Home/x" + String(repeating: "👨‍👩‍👧‍👦", count: 60))))
        let delivered = try await deliver(fixture, fixture.book([event]))
        #expect(delivered.fileName == "Veyrandi 2026-09 \(fixture.space.rawValue.uuidString).csv")
        #expect(!delivered.fileName.contains("/"))
        #expect(delivered.fileName.utf8.count <= 255)
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: delivered.fileName).path))
    }
}
