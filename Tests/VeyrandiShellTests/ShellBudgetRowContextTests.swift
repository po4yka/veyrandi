import Testing

struct ShellBudgetRowContextTests {
    private static let headers = [
        "Dec 20, 2026 – Jan 19, 2027", "Nov 20, 2026 – Dec 19, 2026", "Oct 20, 2026 – Nov 19, 2026",
    ]
    private static let termStart = 12
    private static var expected: [[String]] {
        headers.flatMap { [[$0], ["Spent", "€0.00"], ["Carried to the next period", "€0.00"], ["Left", "€150.00"]] }
            + [
                ["Expense limit"], ["Currency", "EUR"], ["Limit", "€150.00"], ["Repeat every", "1 month"],
                ["Start date", "Oct 20, 2026"], ["Repeat until", "Oct 20, 2027"], ["No rollover"],
            ]
    }

    @Test func completeInventoryResolvesInOrder() {
        #expect(Self.expected.count == 19)
        #expect(ShellBudgetRowContext.resolve(Self.expected, expected: Self.expected) == Array(0..<19))
    }

    @Test func aMiddleBlockMapsToItsOwnRows() {
        #expect(ShellBudgetRowContext.resolve(Array(Self.expected[4...7]), expected: Self.expected) == [4, 5, 6, 7])
    }

    @Test(arguments: [4, 8], [1, 2, 3])
    func aLeadingSuffixUsesTheFollowingHeader(header: Int, count: Int) {
        let current = Array(Self.expected[(header - count)...(header + 3)])
        #expect(
            ShellBudgetRowContext.resolve(current, expected: Self.expected) == Array((header - count)...(header + 3)))
    }

    @Test(arguments: [0, 1, 2, 3])
    func aRetainedBlockCanBeAnExactPrefix(facts: Int) {
        let current = Array(Self.expected[4...(4 + facts)])
        #expect(ShellBudgetRowContext.resolve(current, expected: Self.expected) == Array(4...(4 + facts)))
    }

    @Test func theLastBlockCanBeFollowedByTheSetupRows() {
        #expect(
            ShellBudgetRowContext.resolve(Array(Self.expected[8...15]), expected: Self.expected) == Array(8...15))
    }

    @Test func setupRowsAloneResolve() {
        #expect(
            ShellBudgetRowContext.resolve(Array(Self.expected[12...18]), expected: Self.expected)
                == Array(12...18))
        #expect(
            ShellBudgetRowContext.resolve(Array(Self.expected[14...16]), expected: Self.expected) == [14, 15, 16])
    }

    private static var invalidCurrent: [[[String]]] {
        let row = Self.expected
        return [
            [], [[]], [row[5], row[6]], [row[4], row[6]], [row[6], row[5], row[7]],
            [row[4], row[5], row[6], row[7], row[12]], [row[4], ["Spent", "€0.01"]], [row[4], ["Unknown", "€0.00"]],
            [row[4], row[4]], [row[8], row[4]], [row[12], row[8]], [row[14], row[12]],
            [["Feb 20, 2027 – Mar 18, 2027"]], [row[4] + ["Unexpected"]], [row[8], row[9], row[10], row[11], row[13]],
        ]
    }

    @Test("Every current row must keep its exact context, order and values", arguments: invalidCurrent)
    func invalidRowsFailClosed(current: [[String]]) {
        #expect(ShellBudgetRowContext.resolve(current, expected: Self.expected) == nil)
    }

    @Test(arguments: [0, 1, 2, 3, 4])
    func invalidExpectedInventoryFailsClosed(mutation: Int) {
        var expected = Self.expected
        switch mutation {
        case 0: expected.removeLast()
        case 1: expected[4] = expected[0]
        case 2: expected[13] = expected[12]
        case 3: expected[1] = ["Left", "€0.00"]
        default: expected[12] = ["Spent", "€0.00"]
        }
        #expect(ShellBudgetRowContext.resolve([expected[4]], expected: expected) == nil)
    }
}
