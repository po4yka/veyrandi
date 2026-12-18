#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

    @Suite("Results of the Transactions root across a book change")
    struct TransactionsResultsBridgeTests {
        private func key(
            _ query: NativeTransactionQuery, space: SpaceID, generation: Revision = .initial, hidden: Bool = false
        ) throws -> TransactionsRoot.ResultsKey {
            .init(
                query: query, spaceID: space, generation: generation, locale: Locale(identifier: "en_US"),
                hidden: hidden, today: try FinancialDate(year: 2026, month: 9, day: 24), lifeTime: nil)
        }

        @Test("The same query keeps its rows while a move to Trash or an Undo changes the book")
        func sameQueryAcrossRevisions() throws {
            let space = SpaceID()
            var search = NativeTransactionQuery()
            search.text = "cash"
            let initial = try key(search, space: space)
            #expect(initial.canBridge(to: try key(search, space: space, generation: Revision(1))))
            let empty = try key(.init(), space: space)
            #expect(empty.canBridge(to: try key(.init(), space: space, generation: Revision(2))))
        }

        @Test("Another query, another book, or hidden amounts do not keep the earlier rows")
        func otherKeys() throws {
            let space = SpaceID()
            var search = NativeTransactionQuery()
            search.text = "cash"
            let initial = try key(.init(), space: space)
            #expect(!initial.canBridge(to: try key(search, space: space, generation: Revision(1))))
            #expect(!initial.canBridge(to: try key(.init(), space: SpaceID())))
            #expect(!initial.canBridge(to: try key(.init(), space: space, hidden: true)))
        }
    }
#endif
