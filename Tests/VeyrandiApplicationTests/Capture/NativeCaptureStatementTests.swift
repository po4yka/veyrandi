import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCaptureStatementTests {
    private func parse(_ rows: String) throws -> NativeCaptureResult {
        NativeCaptureParser.parse(
            try NativeCaptureInput(
                source: .document, text: rows, today: FinancialDate(year: 2026, month: 9, day: 24),
                localeIdentifier: "en_US", categoryNames: []))
    }

    @Test(
        "Each statement row becomes a draft or is named",
        arguments: [
            "2026-09-03,Refund LIDL,25.00,EUR", "2026-09-04,Salary ACME,2100.00,EUR",
            "2026-09-05 Total Energies 40.00", "2026-09-06 New Balance store 89.90", "2026-09-07 Card payment",
            "2026-09-05 Total Energies 40", "Total Energies 40.00",
        ])
    func everyRow(row: String) throws {
        let spent = ["2026-09-01,Coffee,-4.50,EUR", "2026-09-02,Lunch,-12.00,EUR"]
        let result = try parse((["Date,Description,Amount,Currency"] + spent + [row]).joined(separator: "\n"))
        #expect(result.items.map(\.quote) == spent)
        #expect(result.notUnderstood == [row])
    }

    @Test("One readable row does not hide the rows that were not read")
    func oneReadableRow() throws {
        let rows = [
            "2026-09-01,Coffee,-4.50,EUR", "2026-09-02,Refund LIDL,25.00,EUR", "2026-09-03,Salary ACME,2100.00,EUR",
        ]
        let result = try parse(rows.joined(separator: "\n"))
        #expect(result.items.map(\.quote) + result.notUnderstood == rows)
    }

    @Test("Headings, periods, totals, and balances are not rows")
    func otherLines() throws {
        let result = try parse(
            """
            Synthetic Bank
            Page 1 of 3
            IBAN DE89 3704 0044 0532 0130 00
            Statement date 2026-09-24
            Balance brought forward 2026-09-01 500.00
            Period 2026-09-01 - 2026-09-24
            Opening balance 2026-09-01 500.00
            2026-09-02 Lidl 12.50
            2026-09-03 Shell 40.00
            Total 52.50
            Closing balance 2026-09-24 447.50
            Closing balance at 2026-09-24 447.50
            """)
        #expect(result.items.count == 2)
        #expect(result.notUnderstood.isEmpty)
    }

    @Test("An invoice with two dates stays one document")
    func invoice() throws {
        let result = try parse("Synthetic Power\nInvoice date 2026-09-01\nDue date 2026-09-15\nTotal due 50.00")
        #expect(result.items.count == 1)
        #expect(result.notUnderstood.isEmpty)
    }
}
