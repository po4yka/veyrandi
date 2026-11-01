import Testing

struct ShellBudgetRowContextTests {
    private static let headers = [
        "Oct 20, 2026 – Nov 19, 2026", "Nov 20, 2026 – Dec 19, 2026", "Dec 20, 2026 – Jan 19, 2027",
        "Jan 20, 2027 – Feb 19, 2027", "Feb 20, 2027 – Mar 19, 2027", "Mar 20, 2027 – Apr 19, 2027",
        "Apr 20, 2027 – May 19, 2027", "May 20, 2027 – Jun 19, 2027", "Jun 20, 2027 – Jul 19, 2027",
        "Jul 20, 2027 – Aug 19, 2027", "Aug 20, 2027 – Sep 19, 2027", "Sep 20, 2027 – Oct 19, 2027",
        "Oct 20, 2027 – Nov 19, 2027",
    ]
    private static var expected: [[String]] {
        [
            ["Expense limit"], ["Currency", "EUR"], ["Limit", "€150.00"], ["Repeat every", "1 month"],
            ["Anchor date", "Oct 20, 2026"], ["Horizon end", "Oct 20, 2027"], ["No rollover"],
        ] + headers.flatMap { [[$0], ["Spending", "€0.00"], ["Outgoing carry", "€0.00"], ["Remaining", "€150.00"]] }
    }

    @Test func precedingHeaderMapsTheActualCompleteBlock() {
        #expect(
            ShellBudgetRowContext.resolve(Array(Self.expected[19...22]), expected: Self.expected) == [19, 20, 21, 22])
    }

    @Test("Observed235 leading purposes need the actual following header, not an assumed period", arguments: [19, 23])
    func observedLazyPrefixRequiresActualNextHeader(header: Int) {
        let current = [["Outgoing carry", "€0.00"], ["Remaining", "€150.00"], Self.expected[header]]
        #expect(ShellBudgetRowContext.resolve(current, expected: Self.expected) == [header - 2, header - 1, header])
    }
}

extension ShellBudgetRowContextTests {
    @Test func completeOriginalInventory() {
        #expect(Self.expected.count == 59)
        #expect(ShellBudgetRowContext.resolve(Self.expected, expected: Self.expected) == Array(0..<59))
    }

    @Test(arguments: Array(stride(from: 11, through: 55, by: 4)), [1, 2, 3])
    func everyLeadingSuffixUsesItsActualFollowingHeader(header: Int, count: Int) {
        let current = Array(Self.expected[(header - count)...(header + 3)])
        #expect(
            ShellBudgetRowContext.resolve(current, expected: Self.expected) == Array((header - count)...(header + 3)))
    }

    @Test(arguments: [0, 1, 2, 3])
    func lastRetainedBlockCanBeAnExactPrefix(facts: Int) {
        let current = Array(Self.expected[19...(19 + facts)])
        #expect(ShellBudgetRowContext.resolve(current, expected: Self.expected) == Array(19...(19 + facts)))
    }

    @Test func completeTermsAndWhollyOmittedIntervalsGiveNoInventedCoverage() {
        #expect(ShellBudgetRowContext.resolve(Array(Self.expected[2...6]), expected: Self.expected) == Array(2...6))
        #expect(ShellBudgetRowContext.resolve(Array(Self.expected[2...10]), expected: Self.expected) == Array(2...10))
        let retained = Array(Self.expected[7...10]) + [Self.expected[19]]
        #expect(ShellBudgetRowContext.resolve(retained, expected: Self.expected) == [7, 8, 9, 10, 19])
    }

    private static var invalidCurrent: [[[String]]] {
        let row = Self.expected
        return [
            [], [[]], [row[21], row[22]], [row[9], row[10], row[7]],
            [row[8], row[9], row[10], row[22], row[23]], [row[22], row[21], row[23]],
            [row[21], row[23]], [row[20], row[22], row[23]],
            [["Outgoing carry", "€1.00"], row[22], row[23]], [row[6], row[21], row[22], row[23]],
            [row[19], row[21]], [row[19], row[20], row[22]], [row[19], row[20], row[23]],
            [row[19], row[20], row[20], row[21], row[22]],
            [row[19], ["Spending", "€0.01"]], [row[19], ["Unknown", "€0.00"]],
            [row[19], row[20], row[5], row[21], row[22]],
            [row[19], row[19]], [row[23], row[19]], [["Feb 20, 2027 – Mar 18, 2027"]],
            [row[19] + ["Unexpected"]], [row[0], row[0]], [row[2], row[1]], [row[2], row[4]],
            [row[2], row[7]], [row[19], row[0]],
        ]
    }

    @Test("Every current represented row must retain exact context, order and values", arguments: invalidCurrent)
    func invalidRepresentedRowsFailClosed(current: [[String]]) {
        #expect(ShellBudgetRowContext.resolve(current, expected: Self.expected) == nil)
    }

    @Test(arguments: [0, 1, 2, 3, 4])
    func invalidExpectedInventoryFailsClosed(mutation: Int) {
        var expected = Self.expected
        switch mutation {
        case 0: expected.removeLast()
        case 1: expected[11] = expected[7]
        case 2: expected[1] = expected[0]
        case 3: expected[8] = ["Remaining", "€0.00"]
        default: expected[0] = ["Spending", "€0.00"]
        }
        #expect(ShellBudgetRowContext.resolve([expected[19]], expected: expected) == nil)
    }
}
