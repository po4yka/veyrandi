import PDFKit
import Testing

struct MacPDFPagesTests {
    @Test func aLongNoteContinuesOnLaterPagesWithoutLosingAmounts() throws {
        let pages = MacPDFPages()
        pages.heading("Счёт · EUR")
        pages.section("Transfer   40.00 EUR")
        pages.line("Fee   0.10 EUR")
        pages.line(String(repeating: "Продолжение записи. ", count: 900))
        pages.section("Closing balance   59.90 EUR")
        let document = try #require(PDFDocument(data: pages.render()))
        #expect(document.pageCount > 1)
        let first = try #require(document.page(at: 0)?.string)
        #expect(first.contains("Счёт"))
        #expect(first.contains("40.00 EUR"))
        #expect(first.contains("0.10 EUR"))
        let last = try #require(document.page(at: document.pageCount - 1)?.string)
        #expect(last.contains("59.90 EUR"))
    }

    @Test func anEmptyExportDoesNotProduceABlankFile() {
        #expect(throws: MacPDFPages.Failure.empty) { try MacPDFPages().render() }
    }
}
