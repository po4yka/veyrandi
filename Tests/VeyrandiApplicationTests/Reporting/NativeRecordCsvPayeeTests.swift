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
        let csv = try NativeRecordListing.csv([event], book: book)
        let lines = csv.split(separator: "\n").map(String.init)
        #expect(lines.count == 2)
        let fields = lines[1].split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        let expected = ["\"[text] Source\"", "\"-12.5\"", "\"EUR\"", "\"[text] Corner Market\"", "\"[text] Food\""]
        #expect(Array(fields[1...5]) == expected)
    }
}
