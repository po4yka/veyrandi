import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCaptureStatementTests {
    private func parse(_ rows: String, source: NativeCaptureSource = .document) throws -> NativeCaptureResult {
        NativeCaptureParser.parse(
            try NativeCaptureInput(
                source: source, text: rows, today: FinancialDate(year: 2026, month: 9, day: 24),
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

    @Test("A photographed statement keeps or names each row")
    func photographedRows() throws {
        let result = try parse(
            """
            Main account statement
            Opening balance 500.00
            20.09.2026 Fuel station 41.50
            21.09.2026 Salary +2100.00
            22.09.2026 Total Energies 40.00
            Closing balance 2518.50
            """, source: .receipt)
        #expect(result.items.map(\.quote) == ["20.09.2026 Fuel station 41.50", "21.09.2026 Salary +2100.00"])
        #expect(result.items.map(\.kind) == [.expense, .income])
        #expect(result.notUnderstood == ["22.09.2026 Total Energies 40.00"])
    }

    @Test("A day heading in a photo dates the rows below it")
    func dayHeadings() throws {
        let result = try parse(
            "20 September 2026\nFuel 41.50\n+2 100.00\nMonday, 21 September 2026\nBookshop 23.90", source: .receipt)
        #expect(result.items.map(\.name) == ["Fuel", "Bookshop"])
        #expect(result.items.map(\.date?.day) == [20, 21])
        #expect(result.notUnderstood == ["+2 100.00"])
    }

    @Test("A day below its row is not given to the next row")
    func daysBelowRows() throws {
        let result = try parse(
            "Fuel 41.50\n20 September 2026\nBookshop 23.90\n21 September 2026", source: .receipt)
        #expect(result.items.map(\.name) == ["Fuel", "Bookshop"])
        #expect(result.items.map(\.issues) == [[.missingDate], [.missingDate]])
    }

    @Test("A day line of a bank app has no year and can follow a period and a sum")
    func bankAppDays() throws {
        let result = try parse(
            """
            Period 01.09.2026 - 30.09.2026
            Spent 1 234.56
            Yesterday
            Lunch 12.00
            Friday, 18 September
            Total Energies 9.00
            Book 20.00
            30 December
            Gift 5.00
            """, source: .receipt)
        #expect(result.items.map(\.name).suffix(3) == ["Lunch", "Book", "Gift"])
        #expect(
            try result.items.compactMap(\.date)
                == [
                    FinancialDate(year: 2026, month: 9, day: 23), FinancialDate(year: 2026, month: 9, day: 18),
                    FinancialDate(year: 2025, month: 12, day: 30),
                ])
        #expect(result.notUnderstood.contains("Total Energies 9.00"))
    }

    @Test("A column name is not a total")
    func columnNames() throws {
        let rows = ["20.09.2026 Пятёрочка 1250,00", "21.09.2026 Такси 450,00"]
        let result = try parse("Дата Описание Сумма\n\(rows.joined(separator: "\n"))", source: .receipt)
        #expect(result.items.map(\.quote) == rows)
    }

    @Test("A day below its row with a currency sign is not given to the next row")
    func daysBelowWholeAmounts() throws {
        let result = try parse("Кофе 350 ₽\n20 сентября 2026\nТакси 450 ₽\n21 сентября 2026", source: .receipt)
        #expect(result.items.map(\.date) == [nil, nil])
    }

    @Test("A file with two day lines stays one document")
    func fileWithTwoDays() throws {
        let result = try parse(
            "ACME\nOrder date\n20.09.2026\nDelivery date\n23.09.2026\nItem A 10.00\nItem B 5.00\nTotal 15.00")
        #expect(result.items.map(\.amount) == [try ExactDecimal("15.00")])
    }

    @Test("A statement with a total and whole amounts keeps its rows")
    func russianHistory() throws {
        let rows = ["20.09.2026 Пятёрочка 1250", "21.09.2026 Такси 450"]
        let result = try parse("История операций\n\(rows.joined(separator: "\n"))\nВсего 1700", source: .receipt)
        #expect(result.items.map(\.quote) == rows)
    }

    @Test(
        "A bill whose rows do not add up stays one record and lists them",
        arguments: [
            ("21.09.2026 Discount -20.00", "Total 180.00", "180"),
            ("21.09.2026 Minibar 8.00", "Subtotal 208.00\nTax 28.00\nTotal 236.00", "236"),
            ("22.09.2026 Visa payment 200.00", "Balance 0.00", nil),
        ] as [(String, String, String?)])
    func unevenBill(row: String, end: String, total: String?) throws {
        let rows = ["20.09.2026 Room 100.00", "21.09.2026 Room 100.00", row]
        let result = try parse("Hotel\n\(rows.joined(separator: "\n"))\n\(end)", source: .receipt)
        #expect(result.items.count == 1)
        #expect(result.items.first?.amount == (try total.map { try ExactDecimal($0) }))
        #expect(result.notUnderstood == rows)
    }

    @Test(
        "A receipt stays one record",
        arguments: [
            "Hotel\n20.09.2026 Room 100.00\n21.09.2026 Room 100.00\nCity tax 4.00\nTotal 204.00",
            "Hotel\n20.09.2026 Room 100.00\n21.09.2026 Room 104.00\nVAT 14.00\nBalance due 204.00",
            "Shop\n20.09.2026 14:33 Check 4521\nBread 200.00\nMilk 4.00\nTotal 204.00\n20.09.2026 14:34 Terminal 7",
            "Shop\n20.09.2026\nBread 200.00\nMilk 4.00\nTotal 204.00\n20.09.2026",
        ])
    func oneReceipt(text: String) throws {
        let result = try parse(text, source: .receipt)
        #expect(result.items.count == 1)
        #expect(result.items.first?.amount == (try ExactDecimal("204")))
        #expect(result.notUnderstood.isEmpty)
    }
}
