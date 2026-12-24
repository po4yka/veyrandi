import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite struct NativePatternBoardTests {
    private func group(_ key: NativePatternKey, _ notWorthIt: Int, of answered: Int) -> NativePatternGroup {
        NativePatternGroup(key: key, answered: answered, notWorthIt: notWorthIt, records: [])
    }

    @Test("The board opens on the group with the highest rate, and ranks categories by rate, then by answers")
    func opensOnTheHighestRate() {
        let groups = [
            group(.category("Books"), 2, of: 2), group(.category("Food"), 1, of: 6),
            group(.category("Clothes"), 3, of: 5), group(.category("Trips"), 0, of: 4),
            group(.weekday(5), 2, of: 6), group(.noTime, 4, of: 9),
        ]
        let board = NativePatternBoard(groups)
        #expect(board.dimension == .category)
        #expect(
            board.rows(groups).map(\.group?.key) == [
                .category("Clothes"), .category("Food"), .category("Trips"), .category("Books"),
            ])
        #expect(board.leading(groups)?.key == .category("Clothes"))
    }

    @Test("Two groups with one rate: the group with more answers leads and has the first place")
    func moreAnswersLeadAtOneRate() {
        let groups = [group(.category("Food"), 3, of: 5), group(.category("Clothes"), 6, of: 10)]
        let board = NativePatternBoard(groups)
        #expect(board.leading(groups)?.key == .category("Clothes"))
        #expect(board.rows(groups).map(\.group?.key) == [.category("Clothes"), .category("Food")])
    }

    @Test("Four answers give no leading group, and the board opens on categories")
    func fourAnswersGiveNoLead() {
        let groups = [group(.category("Books"), 4, of: 4), group(.weekday(1), 4, of: 4)]
        let board = NativePatternBoard(groups)
        #expect(board.dimension == .category)
        #expect(board.leading(groups) == nil)
    }

    @Test("A new answer keeps the place and the identity of each category until the next turn")
    func aNewAnswerKeepsThePlaces() {
        let before = [group(.category("Books"), 2, of: 4), group(.category("Food"), 1, of: 5)]
        var board = NativePatternBoard(before)
        let after = [
            group(.category("Books"), 3, of: 5), group(.category("Food"), 1, of: 5),
            group(.category("Trips"), 1, of: 1),
        ]
        #expect(board.rows(before).map(\.id) == [0, 1])
        #expect(
            board.rows(after).map(\.group?.key) == [.category("Food"), .category("Books"), .category("Trips")])
        #expect(board.rows(after).map(\.id) == [0, 1, 2])
        board.turn(to: .category, in: after)
        #expect(
            board.rows(after).map(\.group?.key) == [.category("Books"), .category("Food"), .category("Trips")])
    }

    @Test("The first answer takes the place of the empty thread, and weekdays keep the order of the week")
    func firstAnswerAndWeekOrder() {
        var board = NativePatternBoard([])
        #expect(board.rows([]) == [NativePatternBoard.Row(id: 0, group: nil)])
        let first = [group(.category("Books"), 0, of: 1), group(.weekday(1), 0, of: 2), group(.weekday(4), 5, of: 5)]
        #expect(board.rows(first).map(\.id) == [0])
        board.turn(to: .weekday, in: first)
        #expect(board.rows(first).map(\.group?.key) == [.weekday(1), .weekday(4)])
        #expect(board.leading(first)?.key == .weekday(4))
    }
}
