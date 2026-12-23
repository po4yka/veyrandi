import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportHindiTests {
    @Test func hindiHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns(
            ["दिनांक", "राशि", "मुद्रा", "खाता", "कैटेगरी", "प्राप्तकर्ता", "विवरण"])
        #expect(columns[.date] == "दिनांक")
        #expect(columns[.amount] == "राशि")
        #expect(columns[.currency] == "मुद्रा")
        #expect(columns[.account] == "खाता")
        #expect(columns[.category] == "कैटेगरी")
        #expect(columns[.payee] == "प्राप्तकर्ता")
        #expect(columns[.note] == "विवरण")
    }

    @Test func indianBankHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns(
            ["Txn Date", "Narration", "Withdrawal Amt.", "Deposit Amt.", "Closing Balance"])
        #expect(columns[.date] == "Txn Date")
        #expect(columns[.amount] == "Withdrawal Amt.")
        #expect(columns[.note] == "Narration")
    }

    @Test func indianAmountsAndDates() throws {
        for text in ["1,50,000.50", "₹1,50,000.50", "Rs. 1,50,000.50"] {
            #expect(try NativeImportValues.amount(text, decimalSeparator: ".") == ExactDecimal("150000.50"))
        }
        #expect(
            NativeImportValues.date("01-Mar-2026", format: "dd-MMM-yyyy")
                == FinancialDate(checkedYear: 2026, month: 3, day: 1))
        #expect(NativeImportValues.dateFormats(for: ["01/03/26"]) == ["dd/MM/yy"])
    }

    @Test func rupeeMarksFitOnlyRupeeAccounts() throws {
        let dollars = try Currency(code: "USD")
        let rupees = try Currency(code: "INR")
        let nepal = try Currency(code: "NPR")
        for text in ["₹500", "Rs. 500", "INR 500", "rs500"] {
            #expect(!NativeImportValues.marksFit(text, currency: dollars))
            #expect(NativeImportValues.marksFit(text, currency: rupees))
        }
        #expect(NativeImportValues.marksFit("Rs 500", currency: nepal))
        #expect(!NativeImportValues.marksFit("INR 500", currency: nepal))
    }

    @Test func hindiRepeatAndAccountWords() {
        #expect(NativeImportRepeat(word: "हर महीने") == .monthly)
        #expect(NativeImportAccountTypes.type("बचत खाता") == .savings)
    }

    @Test func foldingKeepsDevanagariVowels() {
        #expect(NativeImportValues.key("काम") != NativeImportValues.key("कम"))
    }
}
