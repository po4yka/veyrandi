import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRecordCsvPayeeTests {
    @Test func theExportNamesTheAccountPayeeAndCategoryOfARecord() throws {
        let fixture = try NativeRecordFixture()
        let metadata = try fixture.metadata
        let payee = try Counterparty(metadata: metadata, name: "Corner Market")
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: fixture.eur("12.50"),
            counterparty: .init(spaceID: fixture.space, id: payee.id))
        let part = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: part, unit: fixture.base.sourceUnit, amount: fixture.eur("-12.50"))
        let split = try ClassificationSplit(
            metadata: metadata, component: part, amount: component.amount, category: fixture.reference(fixture.food))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(components: [component], movements: [movement], classifications: [split]))
        let command = try fixture.base.command("payee", [.counterparty(payee), .event(event)], detailed: true)
        let base = try fixture.book([fixture.event(.income, "5")])
        let book = try base.applying(command, at: fixture.later).book
        let csv = try NativeRecordCSV.encode([event.id], book: book)
        let rows = try NativeBankFileReader.read(csv.data, fileName: "Records.csv").sheets[0].rows
        #expect(rows.count == 1)
        #expect(Array(rows[0][2...5]) == ["-12.5", "EUR", "[text] Source", "[text] Food"])
        #expect(rows[0][7] == "[text] Corner Market")
        #expect(rows[0][11] == split.id.rawValue.uuidString)
        #expect(Array(rows[0][12...13]) == ["12.5", "EUR"])
        #expect(Array(rows[0][15...16]) == ["12.5", "EUR"])
    }

    @Test func splitAllocationsKeepOneCashMovementAndTwoExactCategories() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "100")
        let initial = try fixture.book([event])
        let command = try NativeRecordSplit.prepare(
            event,
            parts: [
                .init(amount: fixture.eur("60"), category: fixture.reference(fixture.food), note: "=SUM(A1)"),
                .init(amount: fixture.eur("40"), category: fixture.reference(fixture.home)),
            ], book: initial, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        let book = try initial.applying(command, at: fixture.later).book
        let csv = try NativeRecordCSV.encode([event.id], book: book)
        let period = try NativeRecordCSV.encode(from: fixture.day, through: fixture.day, book: book)
        #expect(period.data == csv.data)
        #expect(period.records == 1 && period.rows == 3)
        let rows = try NativeBankFileReader.read(csv.data, fileName: "Records.csv").sheets[0].rows
        #expect(rows.map { $0[1] } == ["expense", "classification", "classification"])
        #expect(rows.map { $0[2] } == ["-100", "", ""])
        #expect(rows.map { $0[5] } == ["", "[text] Food", "[text] Home"])
        #expect(rows.map { $0[12] } == ["", "60", "40"])
        #expect(rows.map { $0[13] } == ["", "EUR", "EUR"])
        #expect(rows[1][14] == "[text] =SUM(A1)")
        #expect(rows.map { $0[15] } == ["100", "", ""])
        #expect(rows.map { $0[16] } == ["EUR", "", ""])
        #expect(Set(rows.map { $0[8] }) == [event.id.rawValue.uuidString])
        #expect(Set(rows.map { $0[9] }).count == 1)
    }
}
