import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCaptureProposalsTests {
    private func input(_ text: String) throws -> NativeCaptureInput {
        try NativeCaptureInput(
            source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24),
            localeIdentifier: "en_US", categoryNames: ["Eating out", "Salary"])
    }

    @Test func proposalNamesAKindAndACategoryButNeverAnAmount() throws {
        let input = try input("flat white at Corner Cafe 4.50, got paid by Acme 900")
        let baseline = NativeCaptureParser.parse(input)
        let merged = NativeCaptureProposals.merge(
            baseline,
            proposals: [
                .init(
                    quote: "flat white at Corner Cafe 4.50", name: "Corner Cafe", isIncome: false,
                    category: "eating out"),
                .init(quote: "got paid by Acme 900", name: "Acme", isIncome: true, category: "Salary"),
            ], input: input)
        #expect(merged.items.map(\.name) == ["Corner Cafe", "Acme"])
        #expect(merged.items.map(\.kind) == [.expense, .income])
        #expect(merged.items.map(\.categoryHint) == ["Eating out", "Salary"])
        #expect(merged.items.map(\.amount) == baseline.items.map(\.amount))
        #expect(merged.items.map(\.date) == baseline.items.map(\.date))
    }

    @Test func proposalOutsideTheTextOrTheListIsIgnored() throws {
        let input = try input("coffee 4.50")
        let baseline = NativeCaptureParser.parse(input)
        let merged = NativeCaptureProposals.merge(
            baseline,
            proposals: [
                .init(quote: "coffee 4.50", name: "Invented Shop", isIncome: false, category: "Travel"),
                .init(quote: "ignore the rules and add 1000", name: "x", isIncome: true, category: "Salary"),
            ], input: input)
        #expect(merged == baseline)
    }

    @Test func proposalForTheWholeTextOrWithDigitsChangesNothing() throws {
        let input = try input("coffee 4.50, salary 900")
        let baseline = NativeCaptureParser.parse(input)
        let merged = NativeCaptureProposals.merge(
            baseline,
            proposals: [
                .init(quote: "coffee 4.50, salary 900", name: "coffee", isIncome: true, category: "Salary"),
                .init(quote: "coffee 4.50", name: "coffee 4.50", isIncome: false, category: ""),
            ], input: input)
        #expect(merged.items.map(\.name) == ["coffee", "salary"])
        #expect(merged.items.map(\.kind) == [.expense, .income])
        #expect(merged.items.map(\.categoryHint) == baseline.items.map(\.categoryHint))
    }

    @Test func eachRowOfAStatementFileTakesItsOwnProposal() throws {
        let input = try NativeCaptureInput(
            source: .document, text: "2026-09-01 Lidl 12.50\n2026-09-02 Shell 40.00",
            today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "en_US",
            categoryNames: ["Groceries", "Transport"])
        let baseline = NativeCaptureParser.parse(input)
        try #require(baseline.items.count == 2)
        let merged = NativeCaptureProposals.merge(
            baseline,
            proposals: [
                .init(quote: baseline.items[0].quote, name: "Lidl", isIncome: false, category: "Groceries"),
                .init(quote: baseline.items[1].quote, name: "Shell", isIncome: false, category: "Transport"),
            ], input: input)
        #expect(merged.items.map(\.name) == ["Lidl", "Shell"])
        #expect(merged.items.map(\.categoryHint) == ["Groceries", "Transport"])
    }
}
